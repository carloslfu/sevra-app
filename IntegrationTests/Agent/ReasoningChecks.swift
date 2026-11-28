import Foundation
import SevraAI
import SevraCore
import SevraNativeAI
import SevraSplash
import SevraSplashGrammar
import SevraSplashText

func checkReasoningBudget() throws {
  try expectEqual(
    WorkbookAgent.numericValues(
      "1. Quantity 0.10 kg\n2. Stock 1,200 and movement −2; .25 per item."),
    Set(["0.1", "1200", "-2", "0.25"]))
  try expectEqual(WorkbookAgent.numericValues("What was the exact batch code and quantity?"), [])
  try expectEqual(WorkbookAgent.numericValues("Quantity 120."), ["120"])
  // Inkling 2 reasons even at effort none, so off keeps a short budget.
  try expectThrows(try NativeReasoning.off.budget(outputTokens: 256))
  try expectEqual(try NativeReasoning.off.budget(outputTokens: 324).tokens, 64)
  try expectEqual(NativeReasoning.off.effort, .none)
  try expectEqual(NativeReasoning.bounded512.effort, .medium)
  let budget = try NativeReasoning.bounded512.budget(outputTokens: 1800)
  try expectEqual(budget.tokens, 512)
  try expectEqual(budget.end, [SplashTextFrontend.Tag.endMessage])
  try expectEqual(budget.alsoEnds, SplashTextFrontend.Tag.endMessage)
  try expectThrows(try NativeReasoning.bounded512.budget(outputTokens: 771))
  try expectEqual(try NativeReasoning.bounded2048.budget(outputTokens: 4096).tokens, 2048)
  try expectThrows(try NativeReasoning.bounded2048.budget(outputTokens: 1800))
  _ = try NativeReasoning.bounded512.budget(outputTokens: 772)
  try expectEqual(
    try NativeReasoning.bounded512.generatedTokens([200001, 200008, 12, 34, 200010, 200001]), 4)
  try expectThrows(try NativeReasoning.bounded512.generatedTokens([200001, 200008, 12, 34]))
  try expectThrows(
    try ContextBudget.validateEnvelope([
      InferenceMessage(
        role: "assistant", content: "",
        reasoning: String(repeating: "r", count: ContextBudget.maximumMessageBytes))
    ]))
  print(
    "PASS bounded reasoning preserves a tool-output reserve and requires a closed thinking block")
}

func checkReasoningGrammar(frontend: SplashTextFrontend, factory: SplashGrammarFactory) throws {
  let policy = try NativeCitationPolicy.make(["message:original"], toolScope: .finish)
  let call = ModelOutput.call(
    "finish",
    #"{"answer":"The code was recorded.","basis":"evidence","citations":["message:original"]}"#)
  let text = ModelOutput.reasoned("Inspect the original. ") + "\n" + call
  let tokens = frontend.encode(text)
  let constraint = try factory.create(grammar: policy.grammar)
  _ = try constraint.masks(
    .chain(committed: [], simulation: [], words: (SplashTextFrontend.vocabularySize + 31) / 32))
  try constraint.finish(committed: tokens, requireComplete: true)
  let stream = try SplashOutputStream(frontend: frontend, tools: policy.outputTools)
  _ = try stream.append(tokens: tokens)
  let parsed = try stream.finish(.stop).0
  try expectEqual(parsed.reasoning.contains("Inspect the original."), true)
  try expectEqual(parsed.text.contains("Inspect the original."), false)
  try expectEqual(parsed.calls.count, 1)
  try policy.validate(parsed.calls[0])
  let forced = try factory.create(grammar: forcedReasoningPrefixGrammar(policy, "𠀋"))
  try forced.finish(
    committed: frontend.encode(ModelOutput.reasoned("𠀋Inspect the original. ") + "\n" + call),
    requireComplete: true)
  let messages: [[String: any Sendable]] = [["role": "user", "content": "Recall the code."]]
  let medium = try frontend.prepare(messages: messages, tools: policy.promptTools(), effort: .medium)
  let none = try frontend.prepare(messages: messages, tools: policy.promptTools(), effort: .none)
  try expectEqual(medium.tokens == none.tokens, false)
  let retained = InferenceMessage(
    role: "assistant", content: "",
    toolCalls: [
      .init(
        id: "lookup", name: "read", inputJSON: "{\"kind\":\"message\",\"ref\":\"original\"}")
    ], reasoning: "Synthetic intermediate plan.")
  let tool = InferenceMessage(
    role: "tool", content: "Original evidence", toolCallId: "lookup", toolName: "read")
  // The request shows the current turn's reasoning and leaves out earlier turns'.
  let user = InferenceMessage(role: "user", content: "Recall the code.")
  func prompt(_ messages: [InferenceMessage]) throws -> String {
    frontend.decode(
      try NativePreparedRequest(
        messages: messages, frontend: frontend, configuredReasoning: .bounded512,
        toolScope: .finish, citationIDs: ["message:original"]
      ).prompt.tokens)
  }
  try expectEqual(try prompt([user, retained, tool]).contains("Synthetic intermediate plan."), true)
  try expectEqual(
    try prompt([user, retained, tool, InferenceMessage(role: "user", content: "Next task")])
      .contains("Synthetic intermediate plan."), false)
  let broken = try SplashOutputStream(frontend: frontend, tools: policy.outputTools)
  _ = try broken.append(tokens: frontend.encode("<|message_model|><|content_thinking|>Still reasoning"))
  try expectEqual(try broken.finish(.length).0.calls.isEmpty, true)
  do {
    let inspection = try NativeCitationPolicy.make([], toolScope: .inspection)
    try expectEqual(inspection.outputTools.map(\.name), ["search", "read", "sql", "run"])
    let grammar = try factory.create(grammar: inspection.grammar)
    let read = ModelOutput.reasoned("Inspect the original. ")
      + ModelOutput.call("read", #"{"kind":"message","ref":"original"}"#)
    try grammar.finish(committed: frontend.encode(read), requireComplete: true)
    let excluded = try factory.create(grammar: inspection.grammar)
    try expectThrows(try excluded.finish(committed: frontend.encode(text), requireComplete: true))
    // The reasoning comes first: a call cannot open the reply.
    let unreasoned = try factory.create(grammar: inspection.grammar)
    try expectThrows(
      try unreasoned.finish(
        committed: frontend.encode(ModelOutput.call("read", #"{"kind":"message","ref":"original"}"#)),
        requireComplete: true))
  }
  print(
    "PASS reasoning prompt, dynamic citation grammar and stream projection agree; unfinished reasoning cannot dispatch"
  )
}

func forcedReasoningPrefixGrammar(_ policy: SplashToolPolicy, _ prefix: String) throws -> String {
  var wrapper = try Value.parse(policy.grammar).object
  var grammars = wrapper["grammars"]!.array
  var main = grammars[0].object
  main["lark_grammar"] = .string(
    main["lark_grammar"]!.text.replacingOccurrences(
      of: "think: <[200001]> <[200008]> TEXT",
      with: "think: <[200001]> <[200008]> " + (try Value.string(prefix).json()) + " TEXT"))
  grammars[0] = .object(main)
  wrapper["grammars"] = .array(grammars)
  return try Value.object(wrapper).json()
}

private actor ReasoningHistoryFixture: WorkbookInference {
  let identity = "synthetic reasoning continuity"
  let lastMetrics: Value = .null
  var step = 0
  func beginRun() { step = 0 }
  func endRun() {}
  func respond(
    messages: [InferenceMessage], directory: URL, cancellation: Cancellation,
    progress: @escaping @Sendable (String) -> Void, toolScope: InferenceToolScope,
    citationIDs: [String]
  ) async throws -> NativeReply {
    step += 1
    if step == 1 {
      try expectEqual(messages.allSatisfy { $0.reasoning.isEmpty }, true)
      return NativeReply(
        text: "",
        calls: [
          .init(
            id: identifier(), name: "sql", inputJSON: "{\"statements\":[\"SELECT 2 + 2\"]}")
        ], reasoning: "Private synthetic intermediate state.")
    }
    try expectEqual(step, 2)
    try expectEqual(messages[messages.count - 2].reasoning, "Private synthetic intermediate state.")
    return NativeReply(
      text: "",
      calls: [
        .init(
          id: identifier(), name: "finish",
          inputJSON: "{\"basis\":\"current_request\",\"answer\":\"4\",\"citations\":[]}")
      ], reasoning: "Private synthetic final state.")
  }
}

func checkReasoningHistory() async throws {
  let root = FileManager.default.temporaryDirectory.appendingPathComponent(
    "sevra-reasoning-history-" + identifier())
  defer { try? FileManager.default.removeItem(at: root) }
  let book = try Workbook.create(at: root, title: "Reasoning privacy")
  let model = ReasoningHistoryFixture()
  for _ in 0..<2 {
    let reply = try await WorkbookAgent.run(
      "What is two plus two? Make no changes.", workbook: book, model: model)
    try expectEqual(reply.answer, "4")
  }
  let history = try encoded(book.messages(limit: 100)).json()
  let payloads = try book.historySlice().payloads
  try expectEqual(history.contains("Private synthetic"), false)
  try expectEqual(try Value.object(payloads).json().contains("Private synthetic"), false)
  // The run keeps each thought for the person to read, and nothing else saved holds it.
  for run in try book.agentRuns() {
    let thoughts = try book.runThoughts(run["id"].text, conversation: run["conversation_id"].text)
    try expectEqual(
      thoughts.map { $0.text },
      ["Private synthetic intermediate state.", "Private synthetic final state."])
  }
  let finishes = payloads.values.filter { $0["tool"].text == "finish" }
  try expectEqual(finishes.count, 2)
  try expectEqual(
    finishes.allSatisfy { $0["arguments"]["basis"].text == "current_request" }, true)
  try expectEqual(try book.verify()["ok"], .bool(true))
  print(
    "PASS reasoning survives tool steps, counts toward context, is saved only as the run's thoughts, and is absent from saved history and later requests"
  )
}
