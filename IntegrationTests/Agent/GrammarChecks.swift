import CryptoKit
import Foundation
import SevraAI
import SevraSplash
import SevraSplashGrammar
import SevraSplashText

func checkWorkbookGrammars(frontend: SplashTextFrontend, factory: SplashGrammarFactory) throws {
  struct Fixture: Decodable {
    struct Case: Decodable {
      struct Step: Decodable {
        let committed: [UInt32]
        let simulation: [UInt32]
        /// Each draft token's parent: the first's is `SplashWire.noParent`, the others earlier.
        let parents: [UInt32]
        let maskSHA256: String
        let forced: [UInt32]
      }
      let name: String
      let choice: String
      let output: String
      let tokens: [UInt32]
      let steps: [Step]
    }
    let toolsSHA256: String
    let cases: [Case]
  }
  let tools = try Data(
    contentsOf: Bundle.module.url(forResource: "workbook-tools", withExtension: "json")!)
  let fixture = try JSONDecoder().decode(
    Fixture.self,
    from: Data(
      contentsOf:
        Bundle.module.url(forResource: "tool-grammar-fixtures", withExtension: "json")!))
  guard SHA256.hash(data: tools).map({ String(format: "%02x", $0) }).joined() == fixture.toolsSHA256
  else {
    throw SplashError("Workbook tool fixtures do not match their declaration bytes")
  }
  var masks = 0
  var largestPrompt = 0
  // Without app authoring, chat can read the app guide but cannot save an app.
  let ordinary = try SplashToolPolicy(
    toolsJSON: NativeTools.serializedDefinitions(nativeAppAuthoring: false), choice: .required)
  let ordinaryPrompt = try frontend.prepare(
    messages: [["role": "user", "content": "Read the workbook."]], tools: ordinary.promptTools(),
    contextLimit: 32768)
  // Inkling 2's tokenizer splits compact JSON about twice as finely as the earlier model's, and its
  // template declares the tools as compact JSON, so the bounds are larger than the earlier 8448 and
  // 10240 (measured November 28, 2026: 10609 ordinary, 13886 authoring).
  guard ordinaryPrompt.tokens.count <= 11264 else {
    throw SplashError(
      "Ordinary tool prompt uses \(ordinaryPrompt.tokens.count) tokens, over its 11264-token check")
  }
  let ordinaryTools = try NativeTools.referenceDefinitions(nativeAppAuthoring: false)
  try expectEqual(ordinaryTools.map(\.name), GeneralTools.names.filter { $0 != "ask" })
  let save = try expectValue(ordinaryTools.first { $0.name == "save" })
  try expectEqual(save.parameters["properties"]["app"], .null)
  let read = try expectValue(ordinaryTools.first { $0.name == "read" })
  try expectEqual(
    read.parameters["properties"]["kind"]["enum"].array.contains(.string("app_guide")), true)
  let layoutPolicy = try SplashToolPolicy(
    toolsJSON: NativeTools.serializedDefinitions(nativeAppAuthoring: false),
    choice: .named("run"))
  let component = #""component":{"id":"stock","type":"app","title":"Stock","spaceID":"app-id"}"#
  for (edit, allowed) in [
    (#"{"operation":"insert","at":"last","# + component + "}", true),
    (#"{"operation":"insert","beforeID":"continue","# + component + "}", true),
    (#"{"operation":"reset"}"#, true),
    (#"{"operation":"title","componentID":"stock","title":"Renamed"}"#, true),
    // A chart replaced into a line keeps chartStyle after its table and before its query.
    (#"{"operation":"replace","componentID":"c1","component":{"id":"c1","type":"chart","title":"T","size":"large","datasetID":"d","chartStyle":"line","query":"SELECT 1 AS a","x":"a","y":"a"}}"#, true),
    (#"{"operation":"insert","# + component + #", "title":"Stock"}"#, false),
    (#"{"operation":"insert","at":"last","# + component + #", "title":"Stock"}"#, false),
    (#"{"operation":"reset","title":"Stock"}"#, false),
    // Only a visual or an image takes visual.
    (#"{"operation":"insert","at":"last","component":{"id":"v","type":"visual","title":"V","visual":{}}}"#, true),
    (#"{"operation":"insert","at":"last","component":{"id":"b","type":"button","title":"B","visual":{}}}"#, false),
  ] {
    let tokens = frontend.encode(
      ModelOutput.reasoned("Edit the view.")
        + ModelOutput.call(
          "run",
          #"{"action":{"name":"view.edit","arguments":{"id":"home","expectedVersion":1,"edits":["#
            + edit + "]}}}"))
    let grammar = try factory.create(grammar: layoutPolicy.grammar)
    if allowed {
      try grammar.finish(committed: tokens, requireComplete: true)
    } else {
      try expectThrows(try grammar.finish(committed: tokens, requireComplete: true))
    }
  }
  print("PASS layout grammar keeps insert labels in components, refuses fields from other edits and a visual on a button")
  // A button keeps its tool binding after other components, including ones with a query, so
  // a view retried after an error can bind its button again. size comes right after title:
  // real-model transcripts wrote id, type, title, size and then stopped, because with size
  // last writing it early closed every later field, definitionBinding and chartStyle too.
  do {
    let savePolicy = try SplashToolPolicy(
      toolsJSON: NativeTools.serializedDefinitions(nativeAppAuthoring: false),
      choice: .named("save"))
    let button = #"{"id":"button1","type":"button","title":"Add","size":"medium","definitionBinding":{"tool":"add_expense"}}"#
    let queryTable = #"{"id":"t1","type":"table","title":"E","datasetID":"e426","query":"SELECT 1 as a"}"#
    let queryMetric = #"{"id":"m1","type":"metric","title":"Total","size":"medium","datasetID":"e426","query":"SELECT 1 as total","y":"total"}"#
    let barChart = #"{"id":"c1","type":"chart","title":"By day","size":"large","datasetID":"e426","chartStyle":"bar","x":"day","y":"amount"}"#
    let lateSize = #"{"id":"button1","type":"button","title":"Add","definitionBinding":{"tool":"add_expense"},"size":"medium"}"#
    for (comps, allowed) in [
      (button, true), (queryTable + "," + queryMetric + "," + button, true), (barChart, true),
      (lateSize, false),
    ] {
      let tokens = frontend.encode(
        ModelOutput.reasoned("Save the view.")
          + ModelOutput.call(
            "save", #"{"view":{"title":"T","definition":{"version":1,"components":["# + comps + "]}}}"))
      let grammar = try factory.create(grammar: savePolicy.grammar)
      if allowed {
        try grammar.finish(committed: tokens, requireComplete: true)
      } else {
        try expectThrows(try grammar.finish(committed: tokens, requireComplete: true))
      }
    }
  }
  print("PASS save grammar takes size right after title, keeps a button's tool binding after query components and refuses size after definitionBinding")
  for item in fixture.cases {
    let choice: SplashToolPolicy.Choice =
      item.choice == "named_finish" ? .named("finish") : item.choice == "auto" ? .auto : .required
    let policy = try SplashToolPolicy(toolsJSON: tools, choice: choice)
    let constraint = try factory.create(grammar: policy.grammar)
    try expectEqual(frontend.encode(item.output), item.tokens)
    for (index, step) in item.steps.enumerated() {
      let reply = try constraint.masks(
        .init(
          committed: step.committed, simulation: step.simulation, parents: step.parents,
          words: (SplashTextFrontend.vocabularySize + 31) / 32))
      let actual = reply.words
      guard reply.forced == step.forced else {
        throw SplashError("Workbook grammar forced tokens differ: \(item.name) step \(index)")
      }
      let hash = actual.withUnsafeBytes {
        SHA256.hash(data: Data($0)).map { String(format: "%02x", $0) }.joined()
      }
      guard hash == step.maskSHA256 else {
        throw SplashError("Workbook grammar differs: \(item.name) step \(index)")
      }
      masks += 1
    }
    try constraint.finish(committed: item.tokens, requireComplete: true)
    let stream = try SplashOutputStream(frontend: frontend, tools: policy.outputTools)
    _ = try stream.append(tokens: item.tokens)
    let output = try stream.finish(.stop).0
    if item.choice != "auto" { try expectEqual(output.calls.count, 1) }
    for call in output.calls { try policy.validate(call) }
    let prompt = try frontend.prepare(
      messages: [["role": "user", "content": "Read the workbook."]], tools: policy.promptTools(),
      contextLimit: 32768)
    largestPrompt = max(largestPrompt, prompt.tokens.count)
    guard prompt.tokens.count <= 14336 else {
      throw SplashError(
        "Authoring tool prompt uses \(prompt.tokens.count) tokens, over its 14336-token check")
    }
    guard !prompt.tokens.isEmpty else { throw SplashError("Workbook tool prompt is empty") }
  }
  print(
    "PASS \(fixture.cases.count) actual-tool grammars, \(masks) exact reference masks, completed argument validation; ordinary prompt \(ordinaryPrompt.tokens.count)/11264, authoring \(largestPrompt)/14336 tokens"
  )
}
