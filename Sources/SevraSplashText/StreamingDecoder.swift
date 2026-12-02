import Foundation
import SevraSplash

/// ByteLevel streaming for the pinned Inkling 2 tokenizer. Verified against Splash's
/// CallbackStreamer and tokenizers DecodeStream. No whole-response redecoding.
/// A worker owns one instance per request; terminal/error state cannot be reused.
///
/// As Splash 1.7.5, a tag is a tag only where the model wrote its token. Text that spells one
/// with ordinary tokens is marked (`spelledTagMark` after the tag's first character), so the
/// output parser reads it as text, and the end of the text that may begin a tag waits for the
/// text after it. The parser removes the marks from all it returns.
public final class SplashTextStream {
  /// Splash's `SPELLED_TAG_MARK`, a Unicode noncharacter no text a reader is given holds.
  public static let spelledTagMark = Unicode.Scalar(UInt32(0xFDD0))!
  private let vocabulary: SplashTextFrontend.ByteVocabulary
  private let offsets: [Int]
  private let special: Set<UInt32>
  private let added: Set<UInt32>
  private let stops: [Data]
  /// The format's tags that are tokens, by ID, and their texts, longest first.
  private let tags: [UInt32: String]
  private let spelled: [[Unicode.Scalar]]
  private var partial: [UInt8] = []
  private var held = ""
  private var stopPending = Data()
  /// The byte lengths of stopPending's pieces, each a tag's or text.
  private var pendingPieces: [(count: Int, tag: Bool)] = []
  /// The end of the text sent that may begin a tag.
  private var unmarked = ""
  private var terminal = false
  private var tokenCount = 0
  private var byteCount = 0
  public private(set) var matchedStop: String?
  public static let maximumBytes = 2 * 1024 * 1024

  init(
    vocabulary: SplashTextFrontend.ByteVocabulary, special: Set<UInt32>,
    added: Set<UInt32>, tags: [String: UInt32] = [:], stopSequences: [String]
  ) throws {
    guard stopSequences.count <= 16,
      stopSequences.allSatisfy({ !$0.isEmpty && $0.utf8.count <= 256 })
    else {
      throw SplashError("Invalid output stop sequences")
    }
    self.vocabulary = vocabulary
    self.special = special
    self.added = added
    stops = stopSequences.map { Data($0.utf8) }
    offsets = vocabulary.offsets
    self.tags = Dictionary(uniqueKeysWithValues: tags.map { ($0.value, $0.key) })
    spelled = tags.keys.sorted { $0.unicodeScalars.count > $1.unicodeScalars.count }
      .map { Array($0.unicodeScalars) }
  }

  /// Returns new visible text only. The transport still owns cancellation and
  /// draining the terminal event when a caller observes matchedStop.
  public func append(_ token: UInt32) throws -> String {
    guard !terminal else { throw SplashError("Text stream has already ended") }
    do {
      guard token < SplashTextFrontend.vocabularySize,
        tokenCount < SplashWire.maxTokens
      else { throw SplashError("Invalid output token") }
      tokenCount += 1
      if matchedStop != nil || special.contains(token) { return "" }
      if let tag = tags[token] {
        // The run of text before a tag ends where it begins: an unfinished character's bytes
        // decode as their replacement, as Splash's `_end_run` decodes the run.
        byteCount += tag.utf8.count
        guard byteCount <= Self.maximumBytes else {
          throw SplashError("Output text exceeds its limit")
        }
        let run = held + String(decoding: partial, as: UTF8.self)
        partial = []
        held = ""
        let text = emit(run)
        return text + emit(tag, tag: true)
      }
      var start = offsets[Int(token)]
      let end = offsets[Int(token) + 1]
      if added.contains(token) && vocabulary.bytes[start] == 0xff {
        // 0xff is a grammar sentinel only for added/padded entries. It can
        // also be an ordinary byte token, which must decode to U+FFFD.
        start += 1
      }
      byteCount += end - start
      guard byteCount <= Self.maximumBytes else {
        throw SplashError("Output text exceeds its limit")
      }
      var bytes = partial
      bytes.append(contentsOf: vocabulary.bytes[start..<end])
      let retained = Self.incompleteSuffix(bytes)
      partial = Array(bytes.suffix(retained))
      held += String(decoding: bytes.dropLast(retained), as: UTF8.self)
      // The reference holds the complete delta until it no longer ends in a
      // replacement character. This includes a literal U+FFFD at the end.
      guard partial.isEmpty, held.unicodeScalars.last?.value != 0xfffd else { return "" }
      let ready = held
      held = ""
      return emit(ready)
    } catch {
      terminal = true
      throw error
    }
  }

  public func finish() throws -> String {
    guard !terminal else { throw SplashError("Text stream has already ended") }
    terminal = true
    if matchedStop != nil { return "" }
    // Splash drops an unfinished character and trailing replacement characters.
    while held.unicodeScalars.last?.value == 0xfffd { held.unicodeScalars.removeLast() }
    var result = emit(held)
    held = ""
    partial = []
    if matchedStop == nil {
      result += sendPending(stopPending.count) + flush()
    }
    return result
  }

  /// Stop sequences match the text as written, tags and spelled tags alike; what they let
  /// through is sent, marked where it spells a tag.
  private func emit(_ text: String, tag: Bool = false) -> String {
    guard !text.isEmpty, matchedStop == nil else { return "" }
    if stops.isEmpty { return send(text, tag: tag) }
    stopPending.append(contentsOf: text.utf8)
    // A piece joins the one before it where both are tags or both text.
    if let last = pendingPieces.last, last.tag == tag {
      pendingPieces[pendingPieces.count - 1].count += text.utf8.count
    } else {
      pendingPieces.append((text.utf8.count, tag))
    }
    var first: (Range<Data.Index>, Int)?
    for (index, stop) in stops.enumerated() {
      if let range = stopPending.range(of: stop),
        first == nil || range.lowerBound < first!.0.lowerBound
      {
        first = (range, index)
      }
    }
    if let first {
      let ready = sendPending(stopPending.distance(from: stopPending.startIndex, to: first.0.lowerBound))
      matchedStop = String(decoding: stops[first.1], as: UTF8.self)
      stopPending = Data()
      pendingPieces = []
      return ready + flush()
    }
    let keep = heldMarkerBytes(stopPending, markers: stops)
    return sendPending(stopPending.count - keep)
  }

  /// Sends the first `length` bytes held for the stop sequences, each piece as a tag's or not.
  private func sendPending(_ length: Int) -> String {
    var length = length
    var result = ""
    while length > 0, let first = pendingPieces.first {
      let count = min(length, first.count)
      let piece = String(decoding: stopPending.prefix(count), as: UTF8.self)
      stopPending = Data(stopPending.dropFirst(count))
      if count == first.count {
        pendingPieces.removeFirst()
      } else {
        pendingPieces[0].count -= count
      }
      result += send(piece, tag: first.tag)
      length -= count
    }
    return result
  }

  /// A tag's token ends any spelling of one before it; other text is marked where it spells a
  /// tag and keeps back its end that may begin one.
  private func send(_ text: String, tag: Bool) -> String {
    guard !text.isEmpty else { return "" }
    if tag || spelled.isEmpty {
      defer { unmarked = "" }
      return unmarked + text
    }
    let (ready, rest) = Self.markSpelledTags(unmarked + text, tags: spelled)
    unmarked = rest
    return ready
  }

  private func flush() -> String {
    defer { unmarked = "" }
    return unmarked
  }

  /// Splash's `mark_spelled_tags`: each tag `text` spells marked after its first character,
  /// longest first from the left, then split before its longest end that may begin a tag.
  static func markSpelledTags(_ text: String, tags: [[Unicode.Scalar]]) -> (String, String) {
    let scalars = Array(text.unicodeScalars)
    var marked: [Unicode.Scalar] = []
    marked.reserveCapacity(scalars.count)
    var index = 0
    scan: while index < scalars.count {
      for tag in tags
      where scalars.count - index >= tag.count
        && scalars[index..<(index + tag.count)].elementsEqual(tag)
      {
        marked.append(tag[0])
        marked.append(spelledTagMark)
        marked.append(contentsOf: tag.dropFirst())
        index += tag.count
        continue scan
      }
      marked.append(scalars[index])
      index += 1
    }
    let longest = tags.map(\.count).max() ?? 0
    func string<S: Sequence>(_ part: S) -> String where S.Element == Unicode.Scalar {
      var view = String.UnicodeScalarView()
      view.append(contentsOf: part)
      return String(view)
    }
    if longest > 1 {
      for length in stride(from: min(marked.count, longest - 1), through: 1, by: -1)
      where tags.contains(where: {
        length < $0.count && marked.suffix(length).elementsEqual($0.prefix(length))
      }) {
        return (string(marked.dropLast(length)), string(marked.suffix(length)))
      }
    }
    return (string(marked), "")
  }

  /// `text` without the marks the stream sets where the model spelled a tag (Splash's `unmark`).
  public static func unmark(_ text: String) -> String {
    guard text.unicodeScalars.contains(spelledTagMark) else { return text }
    var view = String.UnicodeScalarView()
    view.append(contentsOf: text.unicodeScalars.filter { $0 != spelledTagMark })
    return String(view)
  }

  /// A valid but unfinished UTF-8 sequence has at most three bytes. Invalid
  /// sequences decode immediately with the same maximal-subpart replacement.
  private static func incompleteSuffix(_ bytes: [UInt8]) -> Int {
    guard !bytes.isEmpty else { return 0 }
    var start = bytes.count - 1
    while start > 0 && (0x80...0xbf).contains(bytes[start]) && bytes.count - start < 4 {
      start -= 1
    }
    let lead = bytes[start]
    let length =
      (0xc2...0xdf).contains(lead)
      ? 2 : (0xe0...0xef).contains(lead) ? 3 : (0xf0...0xf4).contains(lead) ? 4 : 0
    let count = bytes.count - start
    guard length > count else { return 0 }
    for position in 1..<count {
      let byte = bytes[start + position]
      guard (0x80...0xbf).contains(byte) else { return 0 }
      if position == 1
        && ((lead == 0xe0 && byte < 0xa0) || (lead == 0xed && byte > 0x9f)
          || (lead == 0xf0 && byte < 0x90) || (lead == 0xf4 && byte > 0x8f))
      {
        return 0
      }
    }
    return count
  }
}

/// Exact UTF-8 matching avoids Swift's canonical-equivalence String comparison
/// when the protocol needs to distinguish bytes and split marker prefixes.
func heldMarkerBytes(_ data: Data, markers: [Data]) -> Int {
  let maximum = min(data.count, (markers.map(\.count).max() ?? 1) - 1)
  guard maximum > 0 else { return 0 }
  for length in stride(from: maximum, through: 1, by: -1) {
    if markers.contains(where: {
      length < $0.count && data.suffix(length).elementsEqual($0.prefix(length))
    }) {
      return length
    }
  }
  return 0
}
