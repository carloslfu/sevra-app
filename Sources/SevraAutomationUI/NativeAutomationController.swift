import Combine
import Foundation
import SevraCore

/// One native app owner. Tests inject a deterministic runner; production supplies
/// the same ProductAI workflow coordinator used by explicit manual Continue.
@MainActor public final class NativeAutomationController: ObservableObject {
  public typealias Runner =
    @Sendable (
      Workbook, WorkflowExecutionSession, Cancellation
    ) async throws -> Value
  public let registry: AutomationDeviceRegistry
  @Published public private(set) var grants: [AutomationDeviceGrant] = []
  @Published public private(set) var statuses: [String: String] = [:]
  /// Automations that could not run when last tried, in words for the person. A run that
  /// never started leaves no saved run to show, so Home reads this.
  @Published public private(set) var problems: [String: String] = [:]
  @Published public private(set) var failure: String?
  /// Other schedules keep running while this shows. `failure` stops all of them.
  @Published public private(set) var notice: String?
  @Published public private(set) var runningID: String?
  @Published public private(set) var gate = "Waiting for Sevra to become active."
  @Published public private(set) var deferred = true
  private let runner: Runner
  private var task: Task<Void, Never>?
  private var cancellation: Cancellation?
  private var cursor = 0
  private var nextChecks: [String: Date] = [:]
  private var seenRevisions: [String: Int] = [:]
  /// The workbook revision and time each check automation last ran its check, and what it
  /// found. A check runs again after a workbook change, or after a minute for checks that
  /// read the date.
  private var lastChecks: [String: CheckMark] = [:]
  struct CheckMark: Sendable {
    let revision: Int
    let at: Date
    let detail: String
  }
  /// How often a check whose workbook did not change runs again.
  nonisolated static let checkInterval: TimeInterval = 60
  public init(registry: AutomationDeviceRegistry, runner: @escaping Runner) {
    self.registry = registry
    self.runner = runner
  }

  public func reload() async {
    do {
      let registry = registry
      let inventory = try await Task.detached { try registry.inventory() }.value
      grants = inventory.grants
      notice =
        inventory.unreadable == 0
        ? nil
        : "A saved schedule on this Mac could not be read and will not run. Open it and enable it again."
      failure = nil
      let ids = Set(grants.map(\.id))
      nextChecks = nextChecks.filter { ids.contains($0.key) }
      statuses = statuses.filter { ids.contains($0.key) }
      problems = problems.filter { ids.contains($0.key) }
    } catch { failure = error.localizedDescription }
  }

  /// A failure in words for the person: advice written for the model is left out.
  nonisolated static func personMessage(_ error: any Error) -> String {
    var text = error.localizedDescription
    for hint in [" SELECT * FROM columns lists", " SELECT name FROM tables lists"] {
      if let cut = text.range(of: hint) { text = String(text[..<cut.lowerBound]) }
    }
    text = text.replacingOccurrences(
      of: #"^(?:sql|automation_check|tool_disabled|stale_tool): "#, with: "",
      options: .regularExpression
    ).replacingOccurrences(of: #"^Statement \d+: "#, with: "", options: .regularExpression)
    if text.hasPrefix("no such table: ") {
      text = "Its table “" + text.dropFirst(15).trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        + "” is no longer in the workbook."
    }
    return text
  }
  /// A busy workbook or a file that is away for a moment is retried and is not a problem yet.
  nonisolated static func passing(_ error: any Error) -> Bool {
    guard let failure = error as? SevraError else { return false }
    return ["busy", "locked", "cancelled", "automation_file", "workbook_busy"].contains(failure.code)
  }

  public func deferWork(_ reason: String) {
    gate = reason
    deferred = true
    cancellation?.cancel(reason: reason)
  }
  /// What a schedule's page says now. A pause outranks the last check, whose next time can pass
  /// while the page stays open.
  public func status(_ grantID: String) -> String {
    deferred ? gate : statuses[grantID] ?? gate
  }

  /// Caller provides current OS/UI eligibility each tick. No retained true state
  /// survives an app restart or loss of focus. Cancellation also fences publication.
  public func poll(now: Date = Date(), deferral: String? = nil) {
    if let deferral {
      deferWork(deferral)
      return
    }
    gate = "Runs while Sevra is active."
    deferred = false
    guard task == nil else { return }
    let control = Cancellation(deadlineAfterSeconds: 240)
    cancellation = control
    let registry = registry
    task = Task {
      defer {
        task = nil
        cancellation = nil
        runningID = nil
      }
      await reload()
      guard !grants.isEmpty, !control.isCancelled, failure == nil else { return }
      for _ in 0..<grants.count {
        let grant = grants[cursor % grants.count]
        cursor = (cursor + 1) % grants.count
        guard (nextChecks[grant.id] ?? .distantPast) <= now else { continue }
        runningID = grant.id
        do {
          let previousRevision = seenRevisions[grant.id]
          let lastCheck = lastChecks[grant.id]
          let result = try await Task.detached(priority: .utility) {
            try Self.prepare(
              registry, grant: grant, now: now,
              previousRevision: previousRevision, lastCheck: lastCheck, cancellation: control)
          }.value
          try control.check()
          nextChecks[grant.id] = result.nextCheck
          statuses[grant.id] = result.detail
          problems[grant.id] = nil
          if let mark = result.check { lastChecks[grant.id] = mark }
          if let runID = result.runID {
            let book = result.book
            let session = try await Task.detached {
              try book.authorizeAutomationWorkflowExecution(result.session, runID: runID)
            }.value
            let run = try await runner(book, session, control)
            try control.check()
            statuses[grant.id] = Self.stateTitle(run["state"].text)
            seenRevisions[grant.id] = try await Task.detached { try book.revision() }.value
          }
        } catch {
          statuses[grant.id] =
            control.isCancelled
            ? "Deferred. Completed work is preserved."
            : Self.personMessage(error)
          if !control.isCancelled, !Self.passing(error) {
            problems[grant.id] = Self.personMessage(error)
          }
          // Busy leases and inaccessible files retry at a bounded rate, without
          // reviving a generation or consuming another occurrence.
          nextChecks[grant.id] = now.addingTimeInterval(30)
        }
        break
      }
    }
  }

  /// Quiescence is required before changing this owner's grant. Cancellation is
  /// cooperative, while live core fences prevent late automatic publication.
  public func quiesce(_ reason: String) async {
    deferWork(reason)
    await task?.value
  }
  package func waitForCurrentPoll() async { await task?.value }

  public func enable(
    _ book: Workbook, exactID: String, expectedGeneration: Int, allowAI: Bool,
    now: Date = Date(), token: String = identifier(), actor: ChangeActor? = nil
  ) async throws {
    await quiesce("Updating device permission.")
    let registry = registry
    let grant = try await Task.detached {
      let session = try book.authorizeAutomationExecution(
        exactID, expectedGeneration: expectedGeneration, after: now, allowAI: allowAI,
        token: token, actor: actor ?? .human("Sevra.native-schedule-enable"))
      return try registry.register(book, session: session)
    }.value
    nextChecks[grant.id] = nil
    seenRevisions[grant.id] = nil
    lastChecks[grant.id] = nil
    await reload()
    statuses[grant.id] = "Enabled on this Mac."
  }

  public func pause(
    _ grant: AutomationDeviceGrant, actor: ChangeActor = .human("Sevra.native-schedule-pause")
  ) async throws {
    // Remove first so another process and any old live capability are fenced.
    let registry = registry
    let removed = try await Task.detached { try registry.remove(grant) }.value
    try require(removed, "stale_automation", "Device permission changed. Refresh before pausing.")
    await quiesce("Pausing schedule.")
    await reload()
    do {
      try await Task.detached {
        let book = try Workbook(registry.resolvedURL(grant))
        let state = try book.automationActivation(grant.activationID)
        guard
          state["source_id"] == .string(grant.sourceID)
            && state["generation"].int == grant.generation
        else { return }
        _ = try book.pauseAutomation(
          grant.activationID, expectedGeneration: grant.generation,
          token: identifier(), actor: actor)
      }.value
    } catch {
      throw SevraError(
        "automation_pause",
        "Scheduling is disabled on this Mac, but its workbook pause could not be recorded. "
          + error.localizedDescription)
    }
  }

  private struct Preparation: Sendable {
    let book: Workbook
    let session: AutomationExecutionSession
    let runID: String?
    let nextCheck: Date
    let detail: String
    var check: CheckMark? = nil
  }
  nonisolated private static func prepare(
    _ registry: AutomationDeviceRegistry, grant: AutomationDeviceGrant, now: Date,
    previousRevision: Int?, lastCheck: CheckMark?, cancellation: Cancellation
  ) throws -> Preparation {
    let (book, session) = try registry.restore(grant, cancellation: cancellation)
    let state = try book.automationActivation(grant.activationID)
    func result(_ runID: String? = nil, _ detail: String, next: Date? = nil) -> Preparation {
      Preparation(
        book: book, session: session, runID: runID,
        nextCheck: next ?? now.addingTimeInterval(10), detail: detail)
    }
    let toolProblem = try book.automationToolProblem(grant.definitionID)
    if let runID = state["active_run_id"].string {
      let run = try book.workflowRun(runID)
      // A run stopped because its tool changed can never continue, and left alone it would
      // hold back every later run. It is stopped here; what it already saved is kept.
      if let toolProblem, run["state"] == .string("needs_attention") {
        _ = try book.cancelWorkflow(runID, token: identifier(), cancellation: cancellation)
        throw SevraError("stale_tool", toolProblem)
      }
      if !["completed", "cancelled"].contains(run["state"].text) {
        if run["state"] == .string("needs_attention") {
          return result(nil, "Needs attention. Open the saved run.")
        }
        if run["state"] == .string("waiting_review"), previousRevision == (try book.revision()) {
          return result(nil, "Waiting for review.")
        }
        return result(runID, "Continuing saved work.")
      }
    }
    // Nothing is started, and no time or new row is used up, until the automation is saved again.
    if let toolProblem { throw SevraError("stale_tool", toolProblem) }
    let definition = try book.applicationDefinition(grant.definitionID)
    if definition.payload["policy"] == .string("check-v1") {
      return try prepareCheck(
        book, session: session, now: now, lastCheck: lastCheck, cancellation: cancellation)
    }
    let schedule = try NativeCalendarSchedule(definition.payload["schedule"])
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    let pending = try book.deviceAutomationPending(session)
    if let instant = pending["due"].string.flatMap(formatter.date(from:)), instant > now {
      return result(
        nil, "Deferred until the saved request is due.",
        next: min(instant, now.addingTimeInterval(60)))
    }
    guard let cursor = formatter.date(from: state["cursor"].text) else {
      throw SevraError("automation_time", "The saved schedule cursor is invalid.")
    }
    let next = try schedule.preview(after: cursor, count: 1, cancellation: cancellation)
    let due = next["occurrences"].array.first?["due"].string.flatMap(formatter.date(from:))
    let covered = state["catch_up_remaining"].int == 0 && due.map { $0 > now } == true
    if covered, pending == .null, let due {
      return result(
        nil, "Next: " + due.formatted(date: .abbreviated, time: .shortened),
        next: min(due, now.addingTimeInterval(60)))
    }
    // A failed dispatch retries every 30 seconds, and each plan saves a Source. With no new slot
    // there is nothing to plan, and dispatch applies the same 24-hour limit to the pending one.
    if !covered {
      let planned = try book.planAutomationOccurrences(
        session.planning, through: now,
        token: identifier(), cancellation: cancellation)
      guard planned["catchUpRemaining"] == .bool(false) else {
        return result(nil, "Catching up on missed times.", next: now)
      }
    }
    let dispatch = try book.dispatchAutomationOccurrence(
      session, observedAt: now,
      token: identifier(), cancellation: cancellation)
    return result(
      dispatch["runID"].string ?? dispatch["run"]["id"].string,
      dispatch["status"] == .string("late")
        ? "Skipped a request older than 24 hours." : "Schedule checked.")
  }

  /// A check automation runs its check when the workbook changed since the last one, or a
  /// minute after it. Rows found after none queue one request, which starts the workflow here.
  nonisolated private static func prepareCheck(
    _ book: Workbook, session: AutomationExecutionSession, now: Date, lastCheck: CheckMark?,
    cancellation: Cancellation
  ) throws -> Preparation {
    let revision = try book.revision()
    func result(_ runID: String?, _ detail: String, checked: Bool) -> Preparation {
      Preparation(
        book: book, session: session, runID: runID, nextCheck: now.addingTimeInterval(10),
        detail: detail,
        check: checked ? CheckMark(revision: revision, at: now, detail: detail) : nil)
    }
    var pending = try book.deviceAutomationPending(session)
    if pending == .null, let lastCheck, lastCheck.revision == revision,
      now.timeIntervalSince(lastCheck.at) < checkInterval
    {
      return result(nil, lastCheck.detail, checked: false)
    }
    var detail = "Check runs while Sevra is active."
    if pending == .null {
      let checked = try book.checkAutomation(
        session.planning, observedAt: now, token: identifier(), cancellation: cancellation)
      detail = checkDetail(checked)
      pending = try book.deviceAutomationPending(session)
    }
    guard pending != .null else { return result(nil, detail, checked: true) }
    let dispatch = try book.dispatchAutomationOccurrence(
      session, observedAt: now, token: identifier(), cancellation: cancellation)
    let runID = dispatch["runID"].string ?? dispatch["run"]["id"].string
    return result(
      runID,
      runID == nil ? detail : "The check found new rows. Starting the workflow.", checked: true)
  }

  /// One plain sentence for what a check found.
  nonisolated static func checkDetail(_ checked: Value) -> String {
    let rows = checked["rows"].int ?? 0
    let found = rows == 1 ? "1 row" : "\(rows) rows"
    switch checked["status"].text {
    case "fired":
      let new = checked["newRows"].int ?? rows
      return "The check found \(new == 1 ? "1 new row" : "\(new) new rows"). Starting the workflow."
    case "repeating":
      return
        "Stopped starting: the check found new rows after every run, as when the automation's own tool adds a row its check finds. Change the check or the tool."
    case "finding": return "The check finds \(found), none new. New rows start it again."
    case "cleared": return "The check finds no rows. It starts when it finds rows."
    default: return "The check finds no rows. It starts when it finds rows."
    }
  }

  nonisolated private static func stateTitle(_ state: String) -> String {
    switch state {
    case "waiting_review": return "Waiting for review."
    case "needs_attention": return "Needs attention. Open the saved run."
    case "completed": return "Completed."
    case "cancelled": return "Stopped."
    default: return "Saved work is ready to continue."
    }
  }
}
