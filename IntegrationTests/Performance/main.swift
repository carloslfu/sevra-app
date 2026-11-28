import CoreFoundation
import CryptoKit
import Darwin
import Foundation
import SevraSplash
import SevraSplashGrammar
import SevraSplashText

// Development-only worker. It exercises the production frontend/transport/
// grammar/output primitives with the same request envelopes as the reference.
func sendable(_ value: Any) throws -> any Sendable {
  switch value {
  case let number as NSNumber:
    if CFGetTypeID(number) == CFBooleanGetTypeID() { return number.boolValue }
    if let integer = Int64(exactly: number) { return integer }
    return number.doubleValue
  case let string as String: return string
  case is NSNull: return NSNull()
  case let array as [Any]: return try array.map(sendable)
  case let object as [String: Any]: return try object.mapValues(sendable)
  default: throw SplashError("Unsupported performance input")
  }
}
func emit(_ value: [String: Any]) throws {
  let bytes = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])
  FileHandle.standardOutput.write(bytes + Data([10]))
}
func now() -> Double { ProcessInfo.processInfo.systemUptime }

do {
  guard CommandLine.arguments.count == 2,
    let config = try JSONSerialization.jsonObject(
      with: Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))) as? [String: Any],
    let engine = config["engine"] as? String, let assembly = config["assembly"] as? String,
    let grammar = config["grammarLibrary"] as? String,
    let digest = config["grammarSHA256"] as? String,
    let context = config["contextTokens"] as? Int,
    let memory = config["memoryBytes"] as? UInt64,
    let cases = config["cases"] as? [[String: Any]]
  else { throw SplashError("Usage: sevra-inference-performance CONFIG.json") }
  var lease: Int32 = -1
  if config["workerOwnsLease"] as? Bool == true {
    let path = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
      "Library/Application Support/Sevra/inference.lock")
    lease = Darwin.open(path.path, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0o600)
    guard lease >= 0, flock(lease, LOCK_EX | LOCK_NB) == 0 else {
      throw SplashError("Inference is busy")
    }
  }
  defer {
    if lease >= 0 {
      flock(lease, LOCK_UN)
      Darwin.close(lease)
    }
  }
  let start = now()
  let frontend = try SplashTextFrontend(
    modelFolder: URL(fileURLWithPath: assembly).appendingPathComponent("tokenizer"))
  let factory = try SplashGrammarFactory(
    frontend: frontend, library: URL(fileURLWithPath: grammar), librarySHA256: digest)
  let helper = try SplashNativeProcess(
    executable: URL(fileURLWithPath: engine),
    arguments: [
      "serve-native", assembly, String(context), String(memory),
      "--persistent-cache", "off", "--idle-sleep", "allow", "--verify-rows", "all",
      "--activations", config["activations"] as? String ?? "bf16",
      "--kv-format", "int8", "--state-format", "fp32", "--ane", "on",
    ],
    timeout: 180)
  defer { helper.close() }
  try emit([
    "ready": true, "pid": ProcessInfo.processInfo.processIdentifier,
    "helperPID": helper.processID, "setupSeconds": now() - start,
    "thermalState": ProcessInfo.processInfo.thermalState.rawValue,
  ])
  var requestID: UInt64 = 0
  while let line = readLine() {
    guard let command = try JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any]
    else { throw SplashError("Invalid performance command") }
    if command["op"] as? String == "close" {
      try emit(["closed": helper.close()])
      break
    }
    guard let index = command["case"] as? Int, cases.indices.contains(index),
      let body = cases[index]["body"] as? [String: Any],
      let messages = body["messages"] as? [[String: Any]],
      let maximum = body["max_tokens"] as? UInt32
    else { throw SplashError("Invalid request case") }
    let began = now()
    // A case names its reasoning effort, or turns thinking on (medium) or leaves it off (none).
    let effort =
      (body["reasoning_effort"] as? String).flatMap(SplashReasoningEffort.init(rawValue:))
      ?? ((body["chat_template_kwargs"] as? [String: Any])?["enable_thinking"] as? Bool == true
        ? .medium : .none)
    var policy: SplashToolPolicy?
    if let tools = body["tools"] as? [[String: Any]] {
      let choice: SplashToolPolicy.Choice
      if let named = body["tool_choice"] as? [String: Any],
        let function = named["function"] as? [String: Any], let name = function["name"] as? String
      {
        choice = .named(name)
      } else {
        choice = .required
      }
      policy = try SplashToolPolicy(
        toolsJSON: JSONSerialization.data(withJSONObject: tools), choice: choice)
    }
    let prompt = try frontend.prepare(
      messages: messages.map { try $0.mapValues(sendable) }, tools: policy?.promptTools(),
      effort: effort, contextLimit: context)
    if let expected = cases[index]["expectedPrompt"] as? [UInt32] {
      guard prompt.tokens == expected,
        cases[index]["expectedGenerationTokens"] as? UInt32 == prompt.generationTokens
      else { throw SplashError("Historical request prompt differs before inference") }
    }
    var constraint: SplashGrammarConstraint?
    if let policy {
      constraint = try factory.create(grammar: policy.grammar)
    } else if let format = body["response_format"] as? [String: Any],
      var schema = (format["json_schema"] as? [String: Any])?["schema"] as? [String: Any]
    {
      // The answer in its frame after the reasoning, as the app's JSON requests ask for it.
      let encoded = String(
        decoding: try JSONSerialization.data(withJSONObject: schema, options: [.sortedKeys]),
        as: UTF8.self)
      constraint = try factory.create(
        grammar: SplashToolPolicy.answerGrammar(schema: encoded), type: "lark")
    }
    var maskTrace: [[String: Any]] = []
    func hashWords(_ words: [UInt32]) -> String {
      let bytes = words.map(\.littleEndian).withUnsafeBytes { Data($0) }
      return SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
    }
    let output = try SplashOutputStream(frontend: frontend, tools: policy?.outputTools ?? [])
    requestID += 1
    var request = SplashWire.Request(
      id: requestID, prompt: prompt.tokens,
      absoluteDeadline: UInt64((Date().timeIntervalSince1970 + 180) * 1e6),
      remainingDeadline: 180_000_000)
    request.generationTokens = prompt.generationTokens
    request.maxOutput = maximum
    request.tokenMask = constraint != nil
    // Every Sevra grammar reasons first, so a constrained request's budget ends that block.
    if constraint != nil {
      let close = SplashTextFrontend.Tag.endMessage
      let budget = body["thinking_token_budget"] as? UInt32 ?? 64
      request.thinking = .init(tokens: budget, end: [close], alsoEnds: close)
    }
    let prepared = now()
    var matchedPrompt = 0
    let result = try helper.generate(
      request, cancelled: { false },
      mask: constraint.map { constraint in
        { query in
          let reply = try constraint.masks(query)
          if config["diagnosticMasks"] as? Bool == true {
            let words = Int(query.words)
            for index in 0..<query.rows {
              // Each row's prefix follows its token's parents through the draft tree.
              let path = query.path(index)
              let prefix = query.committed + path
              let row = Array(reply.words[(index * words)..<((index + 1) * words)])
              maskTrace.append([
                "tokenCount": prefix.count, "prefixSHA256": hashWords(prefix),
                "maskSHA256": hashWords(row), "committedCount": query.committed.count,
                "simulationTokens": path,
              ])
            }
          }
          return reply
        }
      },
      event: { event in
        if case .tokens(_, _, let tokens) = event { _ = try output.append(tokens: tokens) }
        if case .start(let start) = event { matchedPrompt = Int(start.matched) }
      })
    try constraint?.finish(committed: result.tokens, requireComplete: result.done.reason == .stop)
    let parsed = try output.finish(result.done.reason).0
    for call in parsed.calls { try policy?.validate(call) }
    if body["response_format"] != nil {
      // This worker's only JSON workload has these three required primitive
      // fields and forbids additional properties. Include its terminal check
      // in timing, as the reference does. This is not a general JSON API.
      guard cases[index]["id"] as? String == "unicode_json",
        let value = try JSONSerialization.jsonObject(with: Data(parsed.text.utf8))
          as? [String: Any],
        Set(value.keys) == Set(["label", "note", "quantity"]),
        value["label"] is String, value["note"] is String,
        let quantity = value["quantity"] as? NSNumber,
        CFGetTypeID(quantity) != CFBooleanGetTypeID(), Int64(exactly: quantity) != nil
      else { throw SplashError("Invalid frozen JSON workload result") }
    }
    let elapsed = now() - began
    // Status is outside request timing. The coordinator samples both process
    // footprints during the request independently of these engine counters.
    let status: Any =
      config["workflowQualification"] as? Bool == true
      ? NSNull()
      : try JSONSerialization.jsonObject(with: helper.status(id: requestID + 1_000_000))
    var observed = request
    observed.id = 1
    observed.absoluteDeadline = 1
    observed.remainingDeadline = 180_000_000
    var row: [String: Any] = [
      "case": index, "id": cases[index]["id"]!, "completeSeconds": elapsed,
      "prepareSeconds": prepared - began,
      "firstTokenSeconds": result.firstTokenSeconds.map { $0 + prepared - began } as Any?
        ?? NSNull(),
      "engineRequestSeconds": result.requestSeconds,
      "prefillSeconds": Double(result.done.prefillMicros) / 1e6,
      "decodeSeconds": Double(result.done.decodeMicros) / 1e6,
      "promptTokens": prompt.tokens, "generationTokens": prompt.generationTokens,
      "matchedPromptTokens": matchedPrompt, "deduplicatedKVTokens": result.done.deduplicated,
      "requestFrame": try observed.encoded().base64EncodedString(),
      "tokens": result.tokens, "text": parsed.text, "reasoning": parsed.reasoning,
      "calls": try parsed.calls.map {
        [
          "name": $0.name,
          "arguments": try JSONSerialization.jsonObject(with: $0.arguments),
        ]
      },
      "finish": result.done.reason.rawValue, "bounded": result.done.bounded,
      "drafted": result.done.drafted, "accepted": result.done.accepted,
      "thermalState": ProcessInfo.processInfo.thermalState.rawValue, "status": status,
    ]
    if config["diagnosticMasks"] as? Bool == true {
      row["maskTrace"] = maskTrace
      row["grammar"] = policy?.grammar ?? ""
    }
    try emit(row)
  }
} catch {
  try? emit(["error": error.localizedDescription])
  exit(1)
}
