import CoreFoundation
import Foundation
import SevraSplash

/// The workbook supplies its own fixed tool names and parameter types. This is
/// projection metadata, not permission to execute or a complete JSON schema.
public struct SplashOutputTool: Sendable {
  public let name: String
  public let parameters: [String: Set<String>]
  public init(name: String, parameters: [String: Set<String>]) {
    self.name = name
    self.parameters = parameters
  }
}

public enum SplashOutputDelta: Sendable, Equatable {
  case text(String)
  case reasoning(String)
}

/// A complete syntactic candidate. The workbook agent must still validate its
/// complete schema, evidence references and authority before dispatching it.
public struct SplashToolCandidate: Sendable {
  public let name: String
  public let arguments: Data
}

public struct SplashParsedOutput: Sendable {
  public let text: String
  public let reasoning: String
  public let calls: [SplashToolCandidate]
  public let finish: SplashWire.Finish
  /// Why an argument was refused. The call is dropped and the model can correct it.
  public let refusal: String?
}

/// Inkling 2's output, as Splash 1.7.5's server/output.py reads its `INKLING2` format;
/// attribution/license: integration/licenses/Splash-Apache-2.0.txt. The model opens each of its
/// messages itself: `<|message_model|>`, then a kind, its text and `<|end_message|>`. Reasoning is
/// `<|content_thinking|>` and may come again after text; the answer's text is `<|content_text|>`
/// (and a tool error's or text-invoked tool's text, which the grammar never writes); a call is
/// `<|message_model|>NAME<|content_invoke_tool_json|>{"name":NAME,"args":{...}}<|end_message|>`.
/// Sevra deliberately refuses ambiguous/unfinished calls, unknown names, duplicate fields, a body
/// laid out otherwise and a body naming another function. Upstream's permissive repair is not
/// action authority. A tag the model spelled with ordinary tokens arrives marked
/// (`SplashTextStream.spelledTagMark`), so it reads as text; the marks are removed from all the
/// parser returns, as Splash's server removes them (`unmark`).
public final class SplashOutputParser {
  private enum State { case between, kind, reasoning, text, name, body, bodyEnd }
  private static let open = Data("<|message_model|>".utf8)
  private static let close = Data("<|end_message|>".utf8)
  private static let thinking = Data("<|content_thinking|>".utf8)
  private static let invoke = Data("<|content_invoke_tool_json|>".utf8)
  private static let textKinds = [
    "<|content_text|>", "<|content_tool_error|>", "<|content_invoke_tool_text|>",
  ].map { Data($0.utf8) }
  private static let kinds = [thinking] + textKinds
  private let tools: [String: SplashOutputTool]
  private var state = State.between
  public var isReasoning: Bool { state == .reasoning }
  private var pending = Data()
  private var terminal = false
  /// Provisional finish.answer only. No reasoning, other parameters or calls.
  public private(set) var answerPreview: String?
  private var bytes = 0
  private var text = ""
  private var reasoning = ""
  private var heldWhitespace = ""
  private var visible: Bool
  private var name: String?
  /// The call's JSON body so far, and the scanner's place in it.
  private var body = Data()
  private var depth = 0
  private var quoted = false
  private var escaped = false
  private var calls: [SplashToolCandidate] = []
  private var refusal: String?

  public init(tools: [SplashOutputTool] = []) throws {
    let validTypes: Set<String> = [
      "string", "number", "integer", "boolean", "null", "object", "array",
    ]
    func validName(_ name: String) -> Bool {
      !name.isEmpty && name.utf8.count <= 256
        && name.utf8.allSatisfy {
          (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0)
            || [45, 46, 95].contains($0)
        }
    }
    guard tools.count <= 128, Set(tools.map(\.name)).count == tools.count,
      tools.allSatisfy({
        validName($0.name) && $0.parameters.count <= 128
          && $0.parameters.allSatisfy({
            validName($0.key) && !$0.value.isEmpty && $0.value.isSubset(of: validTypes)
          })
      })
    else {
      throw SplashError("Unsupported workbook tool projection")
    }
    self.tools = Dictionary(uniqueKeysWithValues: tools.map { ($0.name, $0) })
    visible = tools.isEmpty
  }

  /// Streams visible text/reasoning only. No tool can escape before finish.
  public func append(_ fragment: String) throws -> [SplashOutputDelta] {
    guard !terminal else { throw SplashError("Output parser has already ended") }
    do {
      bytes += fragment.utf8.count
      guard bytes <= SplashTextStream.maximumBytes else {
        throw SplashError("Model output exceeds its limit")
      }
      var events: [SplashOutputDelta] = []
      pending.append(contentsOf: fragment.utf8)
      try consume(into: &events)
      return events
    } catch {
      terminal = true
      throw error
    }
  }

  /// Only a successful native terminal may return calls. Truncated/cancelled
  /// results preserve display text but discard even previously closed calls.
  public func finish(_ reason: SplashWire.Finish) throws -> (
    SplashParsedOutput, [SplashOutputDelta]
  ) {
    guard !terminal else { throw SplashError("Output parser has already ended") }
    terminal = true
    var events: [SplashOutputDelta] = []
    // A complete call may end without its close, as a model that stops right after the object.
    if reason == .stop,
      [State.kind, .name, .body].contains(state) || (state == .bodyEnd && !pending.isEmpty)
    {
      throw SplashError("Model ended inside a tool call")
    }
    switch state {
    case .reasoning:
      emitReasoning(String(decoding: pending, as: UTF8.self), into: &events)
    case .text:
      emitText(String(decoding: pending, as: UTF8.self), into: &events)
    case .between:
      // A tag the end cut off is not text; anything else outside a message shows as written.
      let partial = reason != .stop && (Self.open.starts(with: pending) || Self.close.starts(with: pending))
      if !partial { emitOutside(String(decoding: pending, as: UTF8.self), into: &events) }
    default:
      break
    }
    if calls.isEmpty && !heldWhitespace.isEmpty {
      text += heldWhitespace
      events.append(.text(heldWhitespace))
    }
    pending = Data()
    heldWhitespace = ""
    let result = SplashParsedOutput(
      text: text, reasoning: reasoning,
      calls: reason == .stop && refusal == nil ? calls : [], finish: reason, refusal: refusal)
    calls = []
    return (result, events)
  }

  private func consume(into events: inout [SplashOutputDelta]) throws {
    while !pending.isEmpty {
      switch state {
      case .between:
        // A stray close is left out, as upstream.
        if let (range, marker) = next(in: pending, tags: [Self.open, Self.close]) {
          emitOutside(String(decoding: pending[..<range.lowerBound], as: UTF8.self), into: &events)
          pending = Data(pending[range.upperBound...])
          if marker == Self.open { state = .kind }
        } else {
          let keep = heldMarkerBytes(pending, markers: [Self.open, Self.close])
          emitOutside(String(decoding: pending.dropLast(keep), as: UTF8.self), into: &events)
          pending = Data(pending.suffix(keep))
          return
        }
      case .kind:
        if let kind = Self.kinds.first(where: { pending.starts(with: $0) }) {
          pending = Data(pending.dropFirst(kind.count))
          state = kind == Self.thinking ? .reasoning : .text
        } else if Self.kinds.contains(where: { $0.starts(with: pending) }) {
          return
        } else if tools.isEmpty {
          // Without tools a call is text, as upstream shows it.
          emitText(String(decoding: Self.open, as: UTF8.self), into: &events)
          state = .between
        } else {
          state = .name
        }
      case .reasoning, .text:
        if let range = pending.range(of: Self.close) {
          let part = String(decoding: pending[..<range.lowerBound], as: UTF8.self)
          if state == .reasoning { emitReasoning(part, into: &events) } else { emitText(part, into: &events) }
          pending = Data(pending[range.upperBound...])
          state = .between
        } else {
          let keep = heldMarkerBytes(pending, markers: [Self.close])
          let part = String(decoding: pending.dropLast(keep), as: UTF8.self)
          if state == .reasoning { emitReasoning(part, into: &events) } else { emitText(part, into: &events) }
          pending = Data(pending.suffix(keep))
          return
        }
      case .name:
        guard let range = pending.range(of: Self.invoke) else {
          guard pending.count <= 256 + Self.invoke.count else {
            throw SplashError("Tool name exceeds its limit")
          }
          return
        }
        guard pending.distance(from: pending.startIndex, to: range.lowerBound) <= 256 else {
          throw SplashError("Tool name exceeds its limit")
        }
        let found = String(decoding: pending[..<range.lowerBound], as: UTF8.self)
        guard tools[found] != nil, calls.count < 16 else {
          throw SplashError("Model named an unavailable tool")
        }
        name = found
        body = Data()
        depth = 0
        quoted = false
        escaped = false
        if text.isEmpty { heldWhitespace = "" }
        pending = Data(pending[range.upperBound...])
        state = .body
      case .body:
        var index = pending.startIndex
        var ended = false
        while index < pending.endIndex {
          let byte = pending[index]
          index += 1
          if body.isEmpty, [9, 10, 13, 32].contains(byte) { continue }
          body.append(byte)
          guard body.count <= 256 * 1024 + 512 else {
            throw SplashError("Tool arguments exceed their limit")
          }
          if quoted {
            if escaped { escaped = false } else if byte == 92 { escaped = true } else if byte == 34 { quoted = false }
          } else if byte == 34 {
            quoted = true
          } else if byte == 123 || byte == 91 {
            depth += 1
          } else if byte == 125 || byte == 93 {
            depth -= 1
            if depth == 0 {
              ended = true
              break
            }
          }
        }
        if name == "finish" { updatePreview() }
        pending = Data(pending[index...])
        guard ended else { return }
        try call()
        state = .bodyEnd
      case .bodyEnd:
        if pending.starts(with: Self.close) {
          pending = Data(pending.dropFirst(Self.close.count))
          state = .between
        } else if Self.close.starts(with: pending) {
          return
        } else {
          throw SplashError("Tool call does not end at its close")
        }
      }
    }
  }

  /// A complete body: the template's object of the call's name and its arguments, exactly as it
  /// writes one, then each argument checked as the workbook keeps it.
  private func call() throws {
    guard let name else { throw SplashError("Tool call has no name") }
    let prefix = Data(("{\"name\":\"" + name + "\",\"args\":").utf8)
    guard body.starts(with: prefix), body.last == 125 else {
      throw SplashError("Tool call body is not laid out as the template writes it")
    }
    let arguments = Data(
      SplashTextStream.unmark(String(decoding: body.dropFirst(prefix.count).dropLast(), as: UTF8.self)).utf8)
    guard arguments.count <= 256 * 1024 else { throw SplashError("Tool arguments exceed their limit") }
    // The output is still well formed, so the generation runs to its normal end and the
    // refusal goes back to the model. Throwing here would close the helper and the request.
    var object: [String: Any] = [:]
    do {
      try checkJSON(arguments)
      guard let parsed = try JSONSerialization.jsonObject(with: arguments) as? [String: Any] else {
        throw SplashError("Tool arguments are not an object")
      }
      object = parsed
    } catch let refused as SplashError {
      refusal = refusal ?? refused.description
    } catch {
      refusal = refusal ?? "Tool arguments are not valid JSON"
    }
    guard let tool = tools[name] else { throw SplashError("Model named an unavailable tool") }
    for (key, value) in object {
      guard let types = tool.parameters[key] else {
        throw SplashError("Tool named an unknown or duplicate parameter")
      }
      // A whole number written with a fraction is an integer, as the workbook's schema check reads it.
      let type = kind(value)
      let whole = type == "number" && (value as? NSNumber).map { $0.doubleValue.rounded() == $0.doubleValue } == true
      if !(types.contains(type) || (type == "integer" && types.contains("number"))
        || (whole && types.contains("integer")))
      {
        refusal = refusal ?? "Tool parameter \(key) needs \(types.sorted().joined(separator: " or "))"
      }
    }
    let data = try JSONSerialization.data(
      withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    calls.append(SplashToolCandidate(name: name, arguments: data))
    self.name = nil
    body = Data()
    visible = false
  }

  /// finish.answer as it is written: the first argument of finish, whose keys the template
  /// sorts, decoded as far as its string goes.
  private func updatePreview() {
    guard tools["finish"]?.parameters["answer"] == ["string"] else { return }
    let bytes = Array(body)
    let prefix = Array("{\"name\":\"finish\",\"args\":".utf8)
    guard bytes.count > prefix.count, bytes.starts(with: prefix) else { return }
    var index = prefix.count
    func skip() { while index < bytes.count, [9, 10, 13, 32].contains(bytes[index]) { index += 1 } }
    func expect(_ literal: String) -> Bool {
      skip()
      let wanted = Array(literal.utf8)
      guard bytes.count >= index + wanted.count, Array(bytes[index..<(index + wanted.count)]) == wanted
      else { return false }
      index += wanted.count
      return true
    }
    guard expect("{"), expect("\"answer\""), expect(":"), expect("\"") else { return }
    var scalars = String.UnicodeScalarView()
    var high: UInt32?
    while index < bytes.count {
      let byte = bytes[index]
      if byte == 34 { break }
      if byte == 92 {
        guard index + 1 < bytes.count else { break }
        let escape = bytes[index + 1]
        if escape == 117 {
          guard index + 6 <= bytes.count,
            let unit = UInt32(String(decoding: bytes[(index + 2)..<(index + 6)], as: UTF8.self), radix: 16)
          else { break }
          index += 6
          if (0xD800..<0xDC00).contains(unit) {
            high = unit
          } else if (0xDC00..<0xE000).contains(unit), let first = high {
            high = nil
            if let scalar = Unicode.Scalar(0x10000 + ((first - 0xD800) << 10) + (unit - 0xDC00)) {
              scalars.append(scalar)
            }
          } else if let scalar = Unicode.Scalar(unit) {
            scalars.append(scalar)
          }
          continue
        }
        let map: [UInt8: Unicode.Scalar] = [
          34: "\"", 92: "\\", 47: "/", 98: "\u{8}", 102: "\u{C}", 110: "\n", 114: "\r", 116: "\t",
        ]
        if let scalar = map[escape] { scalars.append(scalar) }
        index += 2
        continue
      }
      // A UTF-8 sequence the stream has not finished stays out of the preview.
      let length = byte < 0x80 ? 1 : byte >= 0xF0 ? 4 : byte >= 0xE0 ? 3 : byte >= 0xC0 ? 2 : 1
      guard index + length <= bytes.count else { break }
      scalars.append(contentsOf: String(decoding: bytes[index..<(index + length)], as: UTF8.self).unicodeScalars)
      index += length
    }
    answerPreview = String(SplashTextStream.unmark(String(scalars)).prefix(16_000))
  }

  private func next(in data: Data, tags: [Data]) -> (Range<Data.Index>, Data)? {
    tags.compactMap { tag in data.range(of: tag).map { ($0, tag) } }
      .min { $0.0.lowerBound < $1.0.lowerBound }
  }
  private func emitReasoning(_ part: String, into events: inout [SplashOutputDelta]) {
    let part = SplashTextStream.unmark(part)
    if !part.isEmpty {
      reasoning += part
      events.append(.reasoning(part))
    }
  }
  /// Text outside any message shows as written; whitespace around calls is held as text is.
  private func emitOutside(_ part: String, into events: inout [SplashOutputDelta]) {
    emitText(part, into: &events)
  }
  private func emitText(_ part: String, into events: inout [SplashOutputDelta]) {
    let part = SplashTextStream.unmark(part)
    guard !part.isEmpty else { return }
    if !visible {
      if part.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        heldWhitespace += part
        return
      }
      visible = true
    }
    let combined = heldWhitespace + part
    heldWhitespace = ""
    text += combined
    events.append(.text(combined))
  }
  private func kind(_ value: Any) -> String {
    if value is String { return "string" }
    if value is NSNull { return "null" }
    if value is [String: Any] { return "object" }
    if value is [Any] { return "array" }
    if let number = value as? NSNumber {
      if CFGetTypeID(number) == CFBooleanGetTypeID() { return "boolean" }
      return ["f", "d"].contains(String(cString: number.objCType)) ? "number" : "integer"
    }
    return "unknown"
  }

  private func significantDigits(_ number: String) -> Substring {
    let mantissa = number.prefix { $0 != "e" && $0 != "E" }.filter(\.isNumber)
    var digits = mantissa.drop { $0 == "0" }
    while digits.last == "0" { digits.removeLast() }
    return digits
  }

  /// Checks the raw arguments before Foundation reads them. Foundation may silently round large
  /// JSON integer literals into floating point, and keeps only one of a repeated key. Workbook
  /// numeric tool inputs must fit Int64; precise decimals and larger identifiers travel as
  /// strings. Check before Foundation allocates nested containers or performs any lossy
  /// conversion.
  private func checkJSON(_ data: Data) throws {
    let bytes = Array(data)
    var index = 0
    var depth = 0
    var quoted = false
    var escaped = false
    var stringStart = 0
    var nodes = 0
    // One entry per open object or array.
    var keys: [Set<String>?] = []
    while index < bytes.count {
      let byte = bytes[index]
      if quoted {
        if escaped {
          escaped = false
        } else if byte == 92 {
          escaped = true
        } else if byte == 34 {
          quoted = false
          var next = index + 1
          while next < bytes.count, [9, 10, 13, 32].contains(bytes[next]) { next += 1 }
          if next < bytes.count, bytes[next] == 58, case .some(.some) = keys.last {
            let literal = Data(bytes[stringStart...index])
            let key = try? JSONSerialization.jsonObject(with: literal, options: [.fragmentsAllowed])
            guard let key = key as? String, keys[keys.count - 1]?.insert(key).inserted == true
            else { throw SplashError("Tool argument repeats a key") }
          }
        }
      } else if byte == 34 {
        quoted = true
        stringStart = index
        nodes += 1
      } else if byte == 91 || byte == 123 {
        depth += 1
        nodes += 1
        guard depth <= 32 else { throw SplashError("Tool argument structure exceeds its limit") }
        keys.append(byte == 123 ? [] : nil)
      } else if byte == 93 || byte == 125 {
        depth -= 1
        _ = keys.popLast()
      } else if byte == 45 || (48...57).contains(byte) {
        let start = index
        while index + 1 < bytes.count && ![9, 10, 13, 32, 44, 93, 125].contains(bytes[index + 1]) {
          index += 1
        }
        let literal = bytes[start...index]
        nodes += 1
        if literal.allSatisfy({ $0 == 45 || (48...57).contains($0) })
          && Int64(String(decoding: literal, as: UTF8.self)) == nil
        {
          throw SplashError("Tool integer is outside the supported range; use a string")
        }
        // Double keeps any 15 significant digits. Past that, it must give back the digits written.
        let number = String(decoding: literal, as: UTF8.self)
        let written = significantDigits(number)
        if written.count > 15, let double = Double(number), double.isFinite,
          significantDigits(String(double)) != written
        {
          throw SplashError("Tool number has more digits than the workbook keeps; use a string")
        }
        guard Double(number)?.isFinite != false else { throw SplashError("Tool argument is not finite") }
      }
      guard nodes <= 65536 else { throw SplashError("Tool argument structure exceeds its limit") }
      index += 1
    }
  }
}
