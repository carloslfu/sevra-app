import Foundation
import SevraAI
import SevraCore

/// A chat request stops when it stops getting anywhere, and closes with the model's own
/// account. A count of steps is only a backstop.
func checkProgressStop() async throws {
  let root = FileManager.default.temporaryDirectory.appendingPathComponent(
    "sevra-progress-" + identifier())
  defer { try? FileManager.default.removeItem(at: root) }
  func book(_ name: String) throws -> Workbook {
    try Workbook.create(at: root.appendingPathComponent(name + ".sevra"), title: name)
  }
  func missing(_ id: String) -> ScriptedCalls.Step {
    call("read_definition", .object(["id": .string(id)]))
  }
  func query(_ statement: String) -> ScriptedCalls.Step {
    call("sql", .object(["statements": .array([.string(statement)])]))
  }

  // The failure this was built for: one action, the same error, different arguments. The
  // second failure brings help in place of the general advice, and the third closes the
  // request with an answer instead of a failed run.
  let stuck = ScriptedCalls([
    missing("one"), missing("two"), missing("three"),
    finish("I could not find that definition.", basis: "unresolved"),
  ])
  let closed = try await WorkbookAgent.run(
    "Open the reorder rule.", workbook: try book("Stuck"), model: stuck, conversationInput: true)
  try expectEqual(closed.state, "interrupted")
  try expectEqual(closed.steps, 4)
  let prompts = await stuck.prompts
  try expectEqual(prompts[1].last?.content.contains("same error as the last attempt"), false)
  try expectEqual(prompts[2].last?.content.contains("same error as the last attempt"), true)
  try expectEqual(prompts[3].last?.content.contains("Host stop:"), true)
  try expectEqual(prompts[3].first?.content.contains("Host stop: The same error came back"), true)
  try expectEqual(prompts[3].first?.conversationInput, false)

  // A closed request whose writes failed still ends in the model's account. The host names
  // the unfinished task once after it, in place of the raw errors.
  func move(_ id: String) -> ScriptedCalls.Step {
    call(
      "edit_space",
      .object([
        "id": .string("home"), "expectedVersion": .number(1),
        "edits": .array([
          .object(["operation": .string("move"), "componentID": .string(id)])
        ]),
      ]))
  }
  let account = "I could not move the cards on Home. Reply “continue” to try again."
  let unsaved = try await WorkbookAgent.run(
    "Tidy my Home.", workbook: try book("Unsaved"),
    model: ScriptedCalls([
      move("attention"), move("continue"), move("shortcuts"), finish(account, basis: "unresolved"),
    ]), conversationInput: true)
  try expectEqual(unsaved.state, "interrupted")
  try expectEqual(unsaved.answer, account + "\n\nCouldn’t finish saving the space.")

  // Once it is closing, the only call left is the answer.
  do {
    _ = try await WorkbookAgent.run(
      "Open the reorder rule.", workbook: try book("Closing"),
      model: ScriptedCalls([missing("one"), missing("two"), missing("three"), missing("four")]))
    throw SevraError("fixture", "A closing request ran another tool.")
  } catch let error as SevraError where error.code == "tool_scope" {}

  // Counterexample: failures that differ are attempts, not a loop. The request stays open.
  let trying = ScriptedCalls([
    missing("one"), query("SELECT * FROM nowhere"), query("SELEC 1"), query("SELECT 1 AS one"),
    finish("Hello.", basis: "general"),
  ])
  let open = try await WorkbookAgent.run(
    "Say hello.", workbook: try book("Trying"), model: trying)
  try expectEqual(open.state, "complete")
  try expectEqual(open.steps, 5)
  try expectEqual(await trying.prompts.last?.first?.content.contains("Host stop:"), false)

  // The backstop is far from where ordinary work ends, and its last steps belong to the
  // answer: a request that only ever reads is closed, not failed.
  try expectEqual(WorkbookAgent.chatStepBackstop >= 48, true)
  let reads = WorkbookAgent.chatStepBackstop - 3
  let endless = ScriptedCalls(
    (1...reads).map { query("SELECT \($0) AS n") } + [finish("Still counting.", basis: "general")])
  let backstopped = try await WorkbookAgent.run(
    "Count for me.", workbook: try book("Endless"), model: endless)
  try expectEqual(backstopped.state, "interrupted")
  try expectEqual(backstopped.steps, reads + 1)
  try expectEqual(
    await endless.prompts.last?.first?.content.contains(
      "Host stop: This request has taken \(reads) steps"), true)
  // Two reads sent in turn, as a model circles between them. Each runs twice. After that the
  // host answers with what it already returned, and a fourth ask closes the request.
  let circling = try book("Circling")
  _ = try circling.chatSQL(
    statements: ["CREATE TABLE parts (name TEXT)", "CREATE TABLE bins (name TEXT)"],
    readOnly: false, token: identifier(), requestSourceID: nil)
  let a = query("SELECT name FROM parts"), b = query("SELECT name FROM bins")
  let turning = ScriptedCalls([
    a, b, a, b, a, b, a, finish("I looked at both tables.", basis: "general"),
  ])
  let circled = try await WorkbookAgent.run(
    "What is in parts and bins?", workbook: circling, model: turning)
  try expectEqual(circled.state, "complete")
  try expectEqual(circled.steps, 8)
  let turns = await turning.prompts
  try expectEqual(turns[4].last?.content.contains("nothing has changed since"), false)
  try expectEqual(turns[5].last?.content.contains("has run 2 times"), true)
  try expectEqual(turns[7].last?.content.contains("has run 3 times"), true)
  print("PASS progress stop: repeated error help and close, differing failures stay open, backstop closes")
}
