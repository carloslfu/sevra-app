import CryptoKit
import Foundation
import SevraCore

/// Success receipts establish storage/navigation outcomes, not semantic fidelity
/// of the generated content. Keep confirmation text within that boundary.
package struct ActionConfirmations {
  private var entries: [Value] = []
  private var inspectedApps = Set<String>()
  package init() {}
  package var evidence: Value { .array(entries) }
  private func recoveredFailure(_ entry: Value, at index: Int) -> Bool {
    guard entry["kind"].text == "failure" else { return false }
    if movedPast(entry, at: index) { return true }
    // Refusing a repeat means the first save stands, so an earlier success settles it too.
    let later = entries.dropFirst(index + 1)
    return (entry["error"].text.contains(Self.repeatRefused) ? entries[...] : later).contains {
      saved in
      if Self.removal(entry, settledBy: saved) { return true }
      if entry["unavailableSelection"] != .null,
        saved["appVersion"] == entry["appVersion"],
        saved["resolvedAppTarget"] == entry["resolvedAppTarget"],
        saved["updatedRows"].array.contains(entry["unavailableSelection"])
      {
        // A supported named action updated the same record after a selection
        // that never dispatched. The original refusal remains in tool history.
        return true
      }
      if let missing = entry["missingAppTarget"].string {
        // Only settle a demonstrated copying error from a known inspection.
        // This never resolves another target or authorizes a worker invocation.
        guard let actual = saved["resolvedAppTarget"].string,
          inspectedApps.contains(actual), entry["routedAction"] != .null,
          entry["routedAction"] == saved["routedAction"]
        else { return false }
        return inspectedApps.filter { Self.isCopiedID(missing, of: $0) } == [actual]
      }
      if entry["validationOnly"] == .bool(true), entry["envelopeRepair"] != .null {
        let repair = entry["envelopeRepair"]
        let removable = Set(repair["removableFields"].array.map(\.text))
        return saved["tool"] == entry["tool"] && saved["appTarget"] == repair["target"]
          && (saved["kind"].text != "failure" || saved["validationOnly"] == .bool(false))
          && repair["inputs"].object.allSatisfy { key, digest in
            let later = saved["inputDigests"][key]
            // A misplaced selector may disappear only when the pre-invocation
            // SDK contract proves it is not a business input with the same name.
            return later == digest
              || (later == .null && removable.contains(key)
                && saved["excludedEnvelopeInputs"].array.contains(.string(key)))
          }
      }
      // A one-level misplaced envelope can omit the outer app ID entirely. Match
      // only an unambiguous exact invocation, including its version and inputs.
      // This repairs reporting; it never repairs or executes the refused call.
      if entry["validationOnly"] == .bool(true),
        !entry["invocation"].text.isEmpty, saved["invocation"] == entry["invocation"],
        saved["tool"] == entry["tool"],
        saved["kind"].text != "failure" || saved["validationOnly"] == .bool(false)
      {
        return true
      }
      if Self.sameTarget(entry, settledBy: saved) { return true }
      // A save refused because the view exists is settled once that view is edited: the
      // model took the refusal's advice, and the edit is the outcome.
      if entry["tool"].text == "save_space", saved["kind"].text == "space_edit",
        entry["error"].text.contains(Self.repeatRefused),
        entry["attempt"].text.caseInsensitiveCompare(saved["title"].text) == .orderedSame
      {
        return true
      }
      if entry["nestedAppEnvelope"] == .bool(true) { return false }
      // A corrected outer envelope must preserve every supplied business input.
      // Adding its missing version must not settle a different transaction.
      if entry["validationOnly"] == .bool(true), entry["appRun"] == .bool(true),
        !entry["inputDigests"].object.allSatisfy({ saved["inputDigests"][$0.key] == $0.value })
      {
        return false
      }
      if entry["inputRepair"] != .null, saved["tool"] == entry["tool"],
        saved["retryGroup"] == entry["retryGroup"], saved["inputRepair"] == .null,
        saved["kind"].text != "failure" || saved["validationOnly"] == .bool(false),
        entry["inputRepair"].object.allSatisfy({ saved["inputDigests"][$0.key] == $0.value })
      {
        return true
      }
      // A call refused before its handler, such as one that named the id under another
      // field, is settled once the same action reaches its handler for a value it carried.
      if entry["tool"].text == "workspace_action", entry["validationOnly"] == .bool(true),
        saved["tool"] == entry["tool"], saved["kind"].text != "failure",
        let action = saved["action"].string, action == entry["action"].string,
        let target = saved["inputID"].string, !target.isEmpty,
        entry["argumentValues"].array.contains(.string(target))
      {
        return true
      }
      // Once the same operation reaches its business handler, an earlier malformed
      // envelope is no longer the current failure. Preserve the handler's refusal
      // and both receipts, without claiming that the action succeeded.
      if entry["tool"].text == "workspace_action", saved["tool"] == entry["tool"],
        entry["validationOnly"] == .bool(true), saved["validationOnly"] == .bool(false),
        saved["retryGroup"] == entry["retryGroup"]
      {
        return true
      }
      if saved["tool"] == entry["tool"] && saved["kind"].text != "failure"
        && (saved["attempt"] == entry["attempt"]
          || (entry["validationOnly"] == .bool(true)
            && saved["retryGroup"] == entry["retryGroup"]))
      {
        return true
      }
      // A model can first choose the fixed-layout tool for a programmable app, or
      // repair an incorrect ID using its exact name. A later checked save settles
      // only those same-app edits. A failed snapshot/restore remains a different action.
      guard saved["kind"].text == "native_app",
        ["save_space", "edit_space", "save_native_app"].contains(entry["tool"].text)
      else { return false }
      return [entry["attempt"].text, entry["appName"].text].contains { target in
        !target.isEmpty
          && (target == saved["targetID"].text
            || target.caseInsensitiveCompare(saved["title"].text) == .orderedSame)
      }
    }
  }
  /// A refused change to a table's shape, such as a UNIQUE constraint or an index, saved
  /// nothing and wrote no rows. Once a later call saved something, the model took another way,
  /// and the refusal is a dead end of its own work, not an unfinished part of the request. A
  /// failed row write is never this: a summary could claim the rows it did not write.
  private func movedPast(_ entry: Value, at index: Int) -> Bool {
    entry["shapeOnly"] == .bool(true)
      && entries.dropFirst(index + 1).contains {
        !["failure", "chat_approval", "cancelled"].contains($0["kind"].text)
      }
  }
  /// A failed removal of a table, such as remove that needed the app, is settled by a later
  /// change that removed that table's rows or the table: the same intent, done another way.
  private static func removal(_ failure: Value, settledBy saved: Value) -> Bool {
    guard failure["kind"].text == "failure", saved["kind"].text == "table_change",
      failure["action"] == .string("remove")
    else { return false }
    let removed = Set(saved["removed"].array.map { $0.text.lowercased() })
    return failure["argumentValues"].array.contains { removed.contains($0.text.lowercased()) }
  }
  /// A failed save of a view or a definition is settled by a later save of the same thing, even
  /// with other arguments: the same view, by title or id, saved or edited; the same definition,
  /// by its kind and title, or, when the failed call named neither, by the very payload that was
  /// then saved. What stands is what the later save saved, and its own line says so.
  private static func sameTarget(_ failure: Value, settledBy saved: Value) -> Bool {
    guard failure["kind"].text == "failure", saved["kind"].text != "failure" else { return false }
    // A save that named no kind saved nothing and named no target. Whatever the model saved
    // after it is that save done: there is nothing else it could have meant.
    if failure["kindlessSave"] == .bool(true) {
      return Self.savedKinds.contains(saved["kind"].text)
    }
    let attempt = failure["attempt"].text
    if ["save_space", "edit_space"].contains(failure["tool"].text),
      ["space", "space_edit"].contains(saved["kind"].text), !attempt.isEmpty
    {
      return attempt.caseInsensitiveCompare(saved["title"].text) == .orderedSame
        || attempt == saved["targetID"].text
    }
    guard ["save_definition", "save_template"].contains(failure["tool"].text),
      saved["tool"] == failure["tool"], saved["kind"].text == "definition"
    else { return false }
    let tried = failure["definitionKey"]
    let made = saved["definitionKey"]
    if let kind = tried["kind"].string, let other = made["kind"].string, kind != other {
      return false
    }
    if let title = tried["title"].string {
      return title.caseInsensitiveCompare(made["title"].text) == .orderedSame
    }
    return tried["payload"].string != nil && tried["payload"] == made["payload"]
  }
  /// The kinds of entry a save leaves: something saved, not a table change or a refusal.
  private static let savedKinds: Set<String> = [
    "tool", "definition", "draft", "native_app", "space", "space_edit", "snapshot",
  ]
  /// The kind, title and payload digest of a definition a call saves, so a later save of the
  /// same one can settle an earlier failure of it.
  private static func definitionKey(_ tool: String, _ arguments: Value) -> Value {
    guard ["save_definition", "save_template"].contains(tool) else { return .null }
    let content = arguments["content"]
    var fields: [String: Value] = [:]
    if let kind = content["kind"].string, !kind.isEmpty { fields["kind"] = .string(kind) }
    if let title = (content["title"].string ?? arguments["title"].string), !title.isEmpty {
      fields["title"] = .string(title)
    }
    if content["payload"] != .null, let json = try? content["payload"].json() {
      fields["payload"] = .string(digest(json))
    }
    return .object(fields)
  }
  /// What a call acted on, so a later success can settle the failure before it.
  private static func attempt(_ tool: String, _ arguments: Value) -> String {
    if tool == "workspace_action" {
      let inputs = arguments["arguments"]
      if arguments["action"].text == "app.run",
        (try? ChatOperations.validate("app.run", arguments: inputs, readOnly: false)) != nil,
        let json = try? Value.array([inputs["id"], inputs["action"], inputs["inputs"]]).json()
      {
        // Refreshing a stale version can retry the same business request. A
        // different payload is a different transaction, even on the same action.
        return "app.run:" + digest(json)
      }
      if arguments["action"] == .string("app.select"),
        let json = try? Value.array([inputs["id"], inputs["target"], inputs["rowID"]]).json()
      {
        return "app.select:" + digest(json)
      }
      return arguments["action"].text + ":" + inputs["id"].text + ":"
        + inputs["action"].text + ":" + inputs["target"].text + ":"
        + inputs["inputs"]["name"].text
    }
    if tool == "save_native_app" {
      return arguments["id"].string ?? arguments["package"]["name"].text
    }
    // A later query settles a failed one only when it set out to do the same thing: the same
    // kinds of change to the same tables. A failed UPDATE is not made good by a SELECT, or by
    // an INSERT the same request also asked for.
    if tool == "sql", case .array(let statements) = arguments["statements"] {
      let pattern =
        "^\\s*(insert\\s+(?:or\\s+\\w+\\s+)?into|update|delete\\s+from|create\\s+table(?:\\s+if\\s+not\\s+exists)?|alter\\s+table|drop\\s+table(?:\\s+if\\s+exists)?)\\s+[\"`\\[]?(\\w+)"
      let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
      let changes = statements.compactMap { statement -> String? in
        let text = statement.text
        guard
          let match = regex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
          let verb = Range(match.range(at: 1), in: text), let table = Range(match.range(at: 2), in: text)
        else { return nil }
        return text[verb].lowercased().split(separator: " ").first.map(String.init)! + " "
          + text[table].lowercased()
      }
      return changes.isEmpty ? "sql:read" : "sql:" + Set(changes).sorted().joined(separator: ",")
    }
    return arguments["content"]["title"].string
      ?? ["id", "title", "target", "subject", "datasetID", "templateReceiptID"].lazy
      .compactMap { arguments[$0].string }.first ?? ""
  }
  /// What a call set out to do, finely enough that a later success with the same intent did
  /// that work: the same components put into the same view, the same tables written the same
  /// way, the same tool saved or run. `attempt` is coarser on purpose, because it settles the
  /// host's own lines, and the model's summary must not describe a part that failed. Empty
  /// when the call's text does not say.
  private static func intent(_ tool: String, _ arguments: Value) -> String {
    // The kinds of component, in any order: a retry that moved a button first did the same work.
    func components(_ list: [Value]) -> String {
      list.map { $0["type"].text }.sorted().joined(separator: " ")
    }
    switch tool {
    case "sql":
      if let name = arguments["tool"].string { return "run " + name }
      return writes(arguments["statements"].array.map(\.text)).joined(separator: ", ")
    case "edit_space":
      let edits = arguments["edits"].array.map {
        $0["operation"].text + " " + ($0["component"]["type"].string ?? $0["componentID"].text)
      }
      return edits.isEmpty ? "" : arguments["id"].text + ": " + edits.joined(separator: ", ")
    case "save_space":
      return arguments["title"].text.lowercased() + ": "
        + components(arguments["definition"]["components"].array)
    case "save":
      return arguments["name"].string.map { arguments["kind"].text + " " + $0 } ?? ""
    default:
      return attempt(tool, arguments)
    }
  }
  /// A plain sql call whose statements write no rows: each one creates, alters or drops a
  /// table, or makes an index.
  private static func shapeOnly(_ tool: String, _ arguments: Value) -> Bool {
    guard tool == "sql", arguments["draft"] != .bool(true), arguments["tool"] == .null else {
      return false
    }
    let statements = arguments["statements"].array.map(\.text)
    return !statements.isEmpty
      && statements.allSatisfy { statement in
        let text = statement.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.range(
          of: #"^(?i)(CREATE|ALTER|DROP)\s+(TABLE|(UNIQUE\s+)?INDEX)\b"#,
          options: .regularExpression) != nil
          && writes([statement]).allSatisfy {
            ["create ", "alter ", "drop "].contains(where: $0.hasPrefix)
          }
      }
  }
  /// Each table a statement creates, alters, drops or changes rows of, with how, such as
  /// "insert visits", in lower case. A quoted value is data, not a statement.
  package static func writes(_ statements: [String]) -> [String] {
    let name = #"\s+["`\[]?([A-Za-z_][A-Za-z0-9_]*)"#
    let patterns = [
      #"\b(INSERT|REPLACE)\s+(?:OR\s+[A-Z]+\s+)?INTO"# + name,
      #"(?<!\bDO\s)\b(UPDATE)(?:\s+OR\s+[A-Z]+)?"# + name,
      #"\b(DELETE)\s+FROM"# + name,
      #"\b(CREATE|ALTER|DROP)\s+TABLE(?:\s+IF\s+(?:NOT\s+)?EXISTS)?"# + name,
    ].map { try! NSRegularExpression(pattern: $0, options: .caseInsensitive) }
    var found = Set<String>()
    for statement in statements {
      let text = statement.replacingOccurrences(
        of: #"'(?:[^']|'')*'"#, with: "''", options: .regularExpression)
      for pattern in patterns {
        for match in pattern.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
          guard let verb = Range(match.range(at: 1), in: text),
            let table = Range(match.range(at: 2), in: text)
          else { continue }
          found.insert((text[verb] + " " + text[table]).lowercased())
        }
      }
    }
    return found.sorted()
  }
  private static func retryGroup(_ arguments: Value) -> String {
    let inputs = arguments["arguments"]
    return arguments["action"].text + ":" + inputs["id"].text + ":"
      + inputs["action"].text + ":" + inputs["target"].text + ":" + inputs["rowID"].text
  }
  private static let envelopeSelectors = ["id", "expectedVersion", "action"]

  private static func invocation(_ tool: String, _ arguments: Value) -> Value {
    guard tool == "workspace_action", arguments["action"].text == "app.run" else { return .null }
    let outer = arguments["arguments"].object
    let envelopeKeys = Self.envelopeSelectors + ["inputs"]
    guard Set(outer.keys).isSubset(of: Set(envelopeKeys + ["arguments"])) else { return .null }
    let nested: [String: Value]
    switch outer["arguments"] {
    case nil: nested = [:]
    case .object(let fields): nested = fields
    default: return .null
    }
    var fields: [String: Value] = [:]
    for key in envelopeKeys {
      if let a = outer[key], let b = nested[key], a != b { return .null }
      fields[key] = outer[key] ?? nested[key]
    }
    let value = Value.object(fields)
    guard (try? ChatOperations.validate("app.run", arguments: value, readOnly: false)) != nil,
      nested.allSatisfy({
        envelopeKeys.contains($0.key) || value["inputs"].object[$0.key] == $0.value
      }),
      let json = try? value.json()
    else { return .null }
    return .string(digest(json))
  }
  private static func isCopiedID(_ supplied: String, of actual: String) -> Bool {
    guard UUID(uuidString: actual) != nil, supplied.utf8.count <= 36 else { return false }
    let exact = actual.lowercased()
    let value = supplied.lowercased()
    let groups = exact.split(separator: "-")
    // A local model may drop one whole UUID group, or miscopy one hex digit.
    if groups.indices.dropFirst().dropLast().contains(where: { removed in
      groups.indices.filter { $0 != removed }.map { groups[$0] }.joined(separator: "-") == value
    }) {
      return true
    }
    return UUID(uuidString: value) != nil
      && zip(value.utf8, exact.utf8).filter { $0 != $1 }.count == 1
  }

  private static func routedAction(_ tool: String, _ arguments: Value) -> Value {
    let call = arguments["arguments"]
    guard tool == "workspace_action", arguments["action"] == .string("app.run"),
      (try? ChatOperations.validate("app.run", arguments: call, readOnly: false)) != nil,
      let json = try? Value.array([call["expectedVersion"], call["action"], call["inputs"]]).json()
    else { return .null }
    return .string(digest(json))
  }

  private static func appTarget(_ tool: String, _ arguments: Value) -> Value {
    let call = arguments["arguments"]
    guard tool == "workspace_action", arguments["action"] == .string("app.run"),
      (try? ChatOperations.validate("app.run", arguments: call, readOnly: false)) != nil,
      let json = try? Value.array([call["id"], call["expectedVersion"], call["action"]]).json()
    else { return .null }
    return .string(digest(json))
  }
  /// Describe two unambiguous formatting repairs for outcome reporting only.
  /// Never dispatch a rewritten call or discard a supplied business value.
  private static func envelopeRepair(_ tool: String, _ arguments: Value) -> Value {
    guard tool == "workspace_action", arguments["action"] == .string("app.run") else {
      return .null
    }
    var fields = arguments["arguments"].object
    let supplied: [String: Value]
    let removable: [String]
    if Set(fields.keys) == ["id", "expectedVersion", "inputs"],
      case .object(var inputs) = fields["inputs"], let action = inputs["action"]?.string,
      !action.isEmpty
    {
      supplied = inputs
      fields["action"] = .string(action)
      inputs.removeValue(forKey: "action")
      fields["inputs"] = .object(inputs)
      removable = ["action"]
    } else if Set(fields.keys) == ["id", "expectedVersion", "action", "arguments"],
      case .object(let inputs) = fields["arguments"]
    {
      // An inner object named inputs belongs to the nested-envelope check.
      if case .object = inputs["inputs"] { return .null }
      supplied = inputs
      // Identical duplicates can be routing noise. A conflicting value is
      // business data unless the corrected invocation preserves it exactly.
      removable = Self.envelopeSelectors.filter { inputs[$0] == fields[$0] }
      fields.removeValue(forKey: "arguments")
      fields["inputs"] = .object(inputs)
    } else {
      return .null
    }
    let target = appTarget(
      tool,
      .object([
        "action": .string("app.run"), "arguments": .object(fields),
      ]))
    guard target != .null else { return .null }
    return .object([
      "target": target, "inputs": inputDigests(.object(supplied)),
      "removableFields": .array(removable.map(Value.string)),
    ])
  }
  private static func excludedEnvelopeInputs(_ result: Value) -> Value {
    guard case .object(let fields) = result["invocationInputContract"] else { return .null }
    return .array(Self.envelopeSelectors.filter { fields[$0] == nil }.map(Value.string))
  }
  private static func digest(_ json: String) -> String {
    SHA256.hash(data: Data(json.utf8)).map { String(format: "%02x", $0) }.joined()
  }
  /// A missing/mistyped declared input never reaches the SDK's business handler.
  /// Inspect structured host evidence, not words chosen by the app's error message.
  private static func repairableInputs(_ arguments: Value, _ result: Value) -> Value {
    guard arguments["action"].text == "app.run", result["changes"].array.isEmpty else {
      return .null
    }
    let call = arguments["arguments"]
    guard case .object(let fields) = result["invocationInputContract"],
      case .object(let inputs) = call["inputs"]
    else { return .null }
    var invalid = !Set(inputs.keys).isSubset(of: Set(fields.keys))
    var preserved: [String: Value] = [:]
    for (key, field) in fields {
      guard let value = inputs[key] else {
        if field["required"] != .bool(false) { invalid = true }
        continue
      }
      switch (field["valueType"].text, value) {
      case ("string", .string), ("boolean", .bool): break
      case ("number", .number(let number)) where number.isFinite: break
      case ("string", _), ("boolean", _), ("number", _):
        invalid = true
        continue
      default: return .null
      }
      if field["required"] != .bool(false), ["text", "record"].contains(field["type"].text),
        value.text.unicodeScalars.allSatisfy({ Self.sdkWhitespace.contains($0) })
      {
        invalid = true
        continue
      }
      preserved[key] = value
    }
    return invalid ? inputDigests(.object(preserved)) : .null
  }
  // Match ECMAScript String.trim, not Foundation's broader whitespace set:
  // U+0085, for example, is a valid nonblank SDK value and must be preserved.
  private static let sdkWhitespace = CharacterSet(
    charactersIn:
      "\u{0009}\u{000A}\u{000B}\u{000C}\u{000D}\u{0020}\u{00A0}\u{1680}\u{2000}\u{2001}\u{2002}\u{2003}\u{2004}\u{2005}\u{2006}\u{2007}\u{2008}\u{2009}\u{200A}\u{2028}\u{2029}\u{202F}\u{205F}\u{3000}\u{FEFF}"
  )
  private static func inputDigests(_ inputs: Value) -> Value {
    .object(
      inputs.object.mapValues { value in
        (try? value.json()).map { .string(digest($0)) } ?? .null
      })
  }
  /// What the host says to the model after a repeat, never to the person.
  private static let repeatRefused = " Do not save it again."
  package var hasUnresolvedFailure: Bool {
    entries.enumerated().contains {
      $0.element["kind"].text == "failure" && !recoveredFailure($0.element, at: $0.offset)
    }
  }

  package mutating func recordFailure(
    tool: String, arguments: Value, result: Value, receiptID: String,
    appTargetNotFound: Bool = false, unchanged: String? = nil
  ) {
    // An edit refused because the view already shows what it asks is an outcome, not a
    // failure: the person reads that nothing needed to change, never the model's refusal.
    if let unchanged {
      entries.append(
        .object([
          "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string("unchanged"),
          "targetID": .string(receiptID), "title": .string(unchanged),
          "spaceID": arguments["id"], "attempt": .string(Self.attempt(tool, arguments)),
          "intent": .string(Self.intent(tool, arguments)),
        ]))
      return
    }
    let task: String
    switch tool {
    case "workspace_action":
      // Discovery/lookup failures carry no mutation outcome, just like other
      // read-only tools. Keep them in tool history without masking a later save.
      guard
        let operation = ChatOperations.operations.first(where: {
          $0.name == arguments["action"].text
        }),
        !operation.readOnly
      else { return }
      task = "that action"
    case "draft": task = "saving the draft"
    case "save_definition", "save_template": task = "saving reusable behavior"
    case "start_workflow": task = "queueing the workflow"
    case "save_native_app": task = "saving the app"
    case "save_space", "edit_space", "restore_space", "pin_space":
      task = "saving the space"
    case "set_space_pinned": task = "changing the shortcut"
    case "open_space", "open_reviews", "open_automation": task = "opening the view"
    case "propose_record", "publish_result", "prepare_action":
      task = "preparing the proposal"
    case "include_archive_members": task = "including the archive files"
    case "prepare_workflow_answer": task = "preparing the answer"
    default:
      guard !WorkbookTools.readOnlyTools.contains(tool) else { return }
      // A sql call that only reads changed nothing, so its failure is not a failed write. A
      // call saves all of its changes or none, so a failed write saved nothing either, but a
      // summary could still describe it, so that one is kept.
      if tool == "sql", arguments["draft"] != .bool(true), arguments["tool"] == .null,
        let statements = arguments["statements"].array.map({ $0.text }) as [String]?,
        !statements.isEmpty,
        statements.allSatisfy({ statement in
          let text = statement.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
          return (text.hasPrefix("SELECT") || text.hasPrefix("WITH"))
            && text.range(
              of: #"\b(?:INSERT|UPDATE|DELETE|REPLACE|CREATE|ALTER|DROP)\b"#,
              options: .regularExpression) == nil
        })
      { return }
      task = "that action"
    }
    entries.append(
      .object([
        "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string("failure"),
        "targetID": .string(receiptID), "title": .string(task),
        "error": result["error"] == .null
          ? .string(result["errors"].array.map(\.text).joined(separator: " ")) : result["error"],
        "attempt": .string(Self.attempt(tool, arguments)),
        "intent": .string(Self.intent(tool, arguments)),
        "retryGroup": .string(Self.retryGroup(arguments)),
        "invocation": Self.invocation(tool, arguments),
        "appTarget": Self.appTarget(tool, arguments),
        "routedAction": Self.routedAction(tool, arguments),
        "missingAppTarget": appTargetNotFound ? arguments["arguments"]["id"] : .null,
        "resolvedAppTarget": result["outcome"] == .string("failed") ? result["id"] : .null,
        "appVersion": result["version"],
        "unavailableSelection": tool == "workspace_action"
          && arguments["action"] == .string("app.select") && result["id"].string != nil
          && result["version"].int != nil && result["outcome"] == .string("failed")
          && result["changes"] == .array([])
          ? result["unavailableSelection"] : .null,
        "envelopeRepair": Self.envelopeRepair(tool, arguments),
        "excludedEnvelopeInputs": Self.excludedEnvelopeInputs(result),
        "inputRepair": Self.repairableInputs(arguments, result),
        "inputDigests": Self.inputDigests(arguments["arguments"]["inputs"]),
        "appRun": .bool(tool == "workspace_action" && arguments["action"].text == "app.run"),
        "nestedAppEnvelope": .bool(
          tool == "workspace_action" && arguments["action"].text == "app.run"
            && arguments["arguments"]["arguments"] != .null),
        "validationOnly": .bool(
          tool == "workspace_action"
            && (try? ChatOperations.validate(
              arguments["action"].text, arguments: arguments["arguments"], readOnly: false)) == nil
        ),
        "appName": .string(tool == "save_native_app" ? arguments["package"]["name"].text : ""),
        "shapeOnly": .bool(Self.shapeOnly(tool, arguments)),
        "kindlessSave": .bool(tool == "save" && arguments["kind"] != .string("tool")),
        "definitionKey": Self.definitionKey(tool, arguments),
        "action": tool == "workspace_action" ? arguments["action"] : .null,
        "argumentValues": .array(
          tool == "workspace_action"
            ? arguments["arguments"].object.keys.sorted().prefix(16).compactMap {
              arguments["arguments"][$0].string.map(Value.string)
            } : []),
      ]))
  }

  package mutating func record(tool: String, arguments: Value, result: Value, receiptID: String) {
    let attempt = Self.attempt(tool, arguments)
    let kind: String
    let id: String
    let title: String
    var qualifier = ""
    // A change that waits for the person: nothing of it is saved, and the host says so.
    if tool != "workspace_action", result["status"] == .string("confirmation_required") {
      entries.append(
        .object([
          "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string("chat_approval"),
          "targetID": .string(receiptID), "title": .string(result["preview"].text),
          "attempt": .string(attempt), "intent": .string(Self.intent(tool, arguments)),
        ]))
      return
    }
    // Rows and tables a sql call, script or tool changed, named by the tables' titles.
    if ["sql", "run", "prepare_action"].contains(tool) {
      let lines = Workbook.tableChangeSummary(result)
      if !lines.isEmpty {
        var removed: [Value] = []
        for change in result["changes"].array where (change["deleted"].int ?? 0) > 0 {
          removed += [change["table"], change["title"]]
        }
        for shape in result["shape"].array where shape["change"] == .string("archived") {
          removed += [shape["table"], shape["title"]]
        }
        entries.append(
          .object([
            "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string("table_change"),
            "targetID": .string(receiptID), "title": .string(lines.joined(separator: " ")),
            "qualifier": .string(result["undo"].string != nil ? "undo" : ""),
            "attempt": .string(attempt), "intent": .string(Self.intent(tool, arguments)),
            "retryGroup": .string(Self.retryGroup(arguments)), "removed": .array(removed),
          ]))
        return
      }
    }
    switch tool {
    case "workspace_action":
      if arguments["action"] == .string("app.inspect"), let id = result["id"].string {
        inspectedApps.insert(id)
      }
      if result["status"] == .string("confirmation_required") {
        kind = "chat_approval"
      } else if result["status"] == .string("cancelled"), result["note"].string != nil,
        ChatOperations.operations.first(where: { $0.name == arguments["action"].text })?.host
          == true
      {
        // The person closed what the host asked them, such as a save panel. The host's note
        // says what did not happen, so the answer cannot claim it did.
        kind = "cancelled"
      } else {
        guard
          ChatOperations.operations.first(where: { $0.name == arguments["action"].text })?.readOnly
            == false
        else { return }
        // Recovery evidence only. The model describes arbitrary business results
        // from the structured receipt; a generic host success label cannot do that.
        kind = "workspace_completion"
      }
      id = receiptID
      title = kind == "cancelled" ? result["note"].text : result["preview"].text
    case "save" where result["saved"].string != nil && arguments["kind"] == .string("tool"):
      kind = "tool"
      id = result["definitionID"].string ?? receiptID
      title = result["saved"].text
    case "save_definition", "save_template":
      guard let value = result["id"].string, let name = result["title"].string else { return }
      kind = "definition"
      id = value
      title = name
    case "draft":
      guard let value = result["id"].string, result["status"].text == "draft" else { return }
      kind = "draft"
      id = value
      title = result["title"].text
    case "save_native_app":
      guard let value = result["spaceID"].string else { return }
      kind = "native_app"
      id = value
      title = result["title"].text
      qualifier = String(result["check"]["assertions"].int ?? 0)
    case "save_space", "edit_space", "restore_space", "pin_space":
      guard let value = result["spaceID"].string ?? result.string else { return }
      kind =
        tool == "pin_space"
        ? "snapshot"
        : tool == "edit_space"
          ? "space_edit"
          : tool == "restore_space" ? "space_restore" : "space"
      id = value
      title = result["title"].string ?? arguments["title"].text
    case "set_space_pinned":
      guard let value = result["spaceID"].string, case .bool(let pinned) = result["pinned"]
      else { return }
      kind = "shortcut"
      id = value
      title = result["title"].text
      qualifier = pinned ? "pinned" : id == "home" ? "permanent" : "unpinned"
    case "open_space", "open_reviews":
      guard result["status"].text == "opened" else { return }
      kind = "opened"
      id = result["spaceID"].string ?? "review-queue"
      title = result["title"].text
    case "propose_record":
      // A meaning outside the set saved nothing, and the model's retry usually rewords the
      // title too. A proposal saved after it is that retry, so it settles the refusal.
      if result["status"].text == "draft",
        let refused = entries.last(where: {
          $0["kind"].text == "failure" && $0["tool"].text == tool
            && $0["error"].text.hasPrefix(Item.meaningRefusal)
        })
      {
        entries.append(
          .object([
            "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string("settled"),
            "targetID": .string(receiptID), "title": .string(""), "attempt": refused["attempt"],
          ]))
        return
      }
      fallthrough
    default:
      // Nothing here to confirm, but a retry that worked settles the failure before it.
      guard
        entries.contains(where: {
          $0["kind"].text == "failure" && $0["tool"].text == tool && $0["attempt"].text == attempt
        })
      else { return }
      kind = "settled"
      id = receiptID
      title = ""
    }
    entries.append(
      .object([
        "receiptID": .string(receiptID), "tool": .string(tool), "kind": .string(kind),
        "targetID": .string(id), "title": .string(title), "qualifier": .string(qualifier),
        "attempt": .string(attempt),
        "intent": .string(Self.intent(tool, arguments)),
        "retryGroup": .string(Self.retryGroup(arguments)),
        "invocation": Self.invocation(tool, arguments),
        "appTarget": Self.appTarget(tool, arguments),
        "routedAction": Self.routedAction(tool, arguments),
        "resolvedAppTarget": result["outcome"] == .string("completed") ? result["id"] : .null,
        "appVersion": result["version"],
        "updatedRows": tool == "workspace_action" && arguments["action"] == .string("app.run")
          && result["outcome"] == .string("completed") && !result["changes"].array.isEmpty
          ? result["updatedRows"] : .null,
        "excludedEnvelopeInputs": Self.excludedEnvelopeInputs(result),
        "inputDigests": Self.inputDigests(arguments["arguments"]["inputs"]),
        "action": tool == "workspace_action" ? arguments["action"] : .null,
        "inputID": tool == "workspace_action" ? arguments["arguments"]["id"] : .null,
        "definitionKey": Self.definitionKey(tool, arguments),
      ]))
  }

  /// Anything the request saved carries choices the host's line cannot name, so the model's
  /// summary stands above the host's lines, which stay as the proof. A request with a write
  /// that failed, a change waiting for the person's approval, or an action the person
  /// cancelled is told by the host alone. A failed call stops mattering once a later call of
  /// the same tool succeeded with the same intent, such as the same tables written the same
  /// way or the same components put into the same view: the model fixed its call and did the
  /// work. A later success with another intent settles the host's own lines but not the
  /// summary, which could describe the part that failed. A refused repeat, where the first
  /// save stands, keeps the summary too.
  package var keepsSummary: Bool {
    var saved = false
    for (index, entry) in entries.enumerated() {
      switch entry["kind"].text {
      case "failure":
        let intent = entry["intent"].text
        let redone =
          !intent.isEmpty
          && entries.dropFirst(index + 1).contains {
            $0["kind"].text != "failure" && $0["tool"] == entry["tool"] && $0["intent"].text == intent
          }
          || entries.dropFirst(index + 1).contains {
            // A whole save that failed, then the same view or definition saved: what the
            // summary describes is what was saved. A failed edit is only part of a view, and
            // the summary could still describe that part, so it keeps the finer rule above.
            Self.removal(entry, settledBy: $0)
              || (entry["tool"].text != "edit_space" && Self.sameTarget(entry, settledBy: $0))
          }
        guard
          redone || movedPast(entry, at: index)
            || (entry["error"].text.contains(Self.repeatRefused) && recoveredFailure(entry, at: index))
        else { return false }
      case "chat_approval", "cancelled": return false
      case "settled", "unchanged": break
      default: saved = true
      }
    }
    return saved
  }

  /// The task the last failure of a tool named, such as "saving the space".
  package func failureTask(_ tool: String) -> String? {
    entries.last { $0["kind"].text == "failure" && $0["tool"].text == tool }?["title"].string
  }

  /// Whether anything this request asked for was saved: a change, not a refusal, a wait for
  /// the person or a cancelled panel.
  package var savedAnything: Bool {
    entries.contains {
      !["failure", "chat_approval", "cancelled", "settled", "unchanged"].contains($0["kind"].text)
    }
  }

  /// Whether the request's only outcome is that what it asked for was already so: an edit
  /// that changed nothing, with nothing saved, failed, waiting or cancelled.
  package var unchangedOnly: Bool {
    entries.contains { $0["kind"].text == "unchanged" } && !savedAnything && !hasUnresolvedFailure
      && !entries.contains { ["chat_approval", "cancelled"].contains($0["kind"].text) }
  }

  /// The title of something a save failed to make, and nothing saved since, that the answer
  /// still speaks of as made, such as "open the Monthly Expenses view" after its save was
  /// refused. A request can save a table and a tool and fail the view, and an account written
  /// at the host's stop describes the plan rather than what happened. A sentence that says the
  /// save failed or was only tried is honest and does not count.
  package func unsavedClaim(in answer: String) -> String? {
    let saves: Set<String> = [
      "save_space", "save_definition", "save_template", "save_native_app", "draft",
    ]
    let sentences = answer.components(separatedBy: CharacterSet(charactersIn: ".!?\n"))
      .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    for (index, entry) in entries.enumerated()
    where entry["kind"].text == "failure" && saves.contains(entry["tool"].text)
      && !recoveredFailure(entry, at: index)
    {
      let title = entry["attempt"].text.trimmingCharacters(in: .whitespaces)
      guard title.count >= 3, UUID(uuidString: title) == nil,
        !entries.contains(where: {
          $0["kind"].text != "failure" && $0["title"].text.caseInsensitiveCompare(title) == .orderedSame
        })
      else { continue }
      if sentences.contains(where: {
        $0.range(of: title, options: [.caseInsensitive, .diacriticInsensitive]) != nil
          && $0.range(of: Self.acknowledgesFailure, options: .regularExpression) == nil
      }) {
        return title
      }
    }
    return nil
  }
  private static let acknowledgesFailure =
    #"(?i)(?:\b(?:not|no|never|cannot|failed|fail|unable|attempted|tried|try|refused|error|needs?)\b|n[’']t\b)"#
  /// What the model is told when its account speaks of `title` as made.
  package static func unsavedFeedback(_ title: String) -> String {
    "“" + title
      + "” was not saved: its save failed and nothing saved it later. Do not describe it as made or tell the user to open or use it. Say in a sentence that it was not saved and why, and what was saved."
  }
  /// The host's lines that the answer does not already say. A model that read an earlier
  /// turn can copy a line such as "Couldn’t finish saving the space." into its own account,
  /// and the same line twice reads as two failures.
  package static func unrepeated(_ lines: String, after answer: String) -> String? {
    let kept = lines.components(separatedBy: "\n").filter { line in
      let text = line.trimmingCharacters(in: .whitespaces)
      return text.isEmpty || !answer.contains(text)
    }
    let text = kept.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    return text.isEmpty ? nil : text
  }

  package var rendered: String? { rendered(excluding: nil) }
  /// A receipt that already speaks for one call leaves that call out of the list. A brief
  /// list follows an account that has already said why: it names each unfinished task once.
  /// `omittingFailuresOf` leaves out a tool's failures that another line already explains.
  package func rendered(
    excluding receiptID: String?, brief: Bool = false, omittingFailuresOf omitted: String? = nil,
    omittingUnchanged: Bool = false
  ) -> String? {
    var seen = Set<String>()
    // Every table change keeps an Undo. The last line that reports one says so, once.
    let undoable = entries.indices.last {
      entries[$0]["kind"].text == "table_change" && entries[$0]["qualifier"].text == "undo"
        && entries[$0]["receiptID"].string != receiptID
    }
    let changeCount = entries.filter { $0["kind"].text == "table_change" }.count
    // The answer's Undo takes back one call. Changes from several calls have no single Undo,
    // so the line does not promise one.
    let changeCalls = Set(
      entries.filter { $0["kind"].text == "table_change" }.map { $0["receiptID"].text }
    ).count
    let lines = entries.enumerated().compactMap { index, entry -> String? in
      let kind = entry["kind"].text
      if recoveredFailure(entry, at: index) || entry["receiptID"].string == receiptID { return nil }
      if kind == "failure", let omitted, entry["tool"].text == omitted { return nil }
      if kind == "unchanged" {
        // Said once, and not at all once a later edit of the same view saved.
        guard !omittingUnchanged, seen.insert("unchanged:" + entry["title"].text).inserted,
          !entries.dropFirst(index + 1).contains(where: {
            $0["kind"].text == "space_edit" && $0["targetID"] == entry["spaceID"]
          })
        else { return nil }
        return entry["title"].text
      }
      let id = entry["targetID"].text
      let qualifier = entry["qualifier"].text
      guard seen.insert(kind + ":" + id + ":" + qualifier).inserted else { return nil }
      // The same refusal of the same task, from calls the model repeated, is one line.
      if kind == "failure",
        !seen.insert("said:" + entry["title"].text + ":" + entry["error"].text).inserted
      {
        return nil
      }
      let title = entry["title"].text.replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "[", with: "\\[").replacingOccurrences(of: "]", with: "\\]")
      switch kind {
      case "chat_approval":
        return title + "\nType **Confirm** to apply this change. Nothing has been applied yet."
      case "definition":
        return "Saved reusable behavior “" + title
          + "”. Business acceptance is separate."
      case "failure":
        // After a save of the same view, a failed edit of it is a later change that did not
        // apply, not the whole view unsaved.
        var task = title
        if let earlier = entries.prefix(index).last(where: {
          ["space", "space_edit"].contains($0["kind"].text) && $0["tool"] == entry["tool"]
            && !entry["attempt"].text.isEmpty
            && ($0["attempt"].text.caseInsensitiveCompare(entry["attempt"].text) == .orderedSame
              || $0["targetID"].text == entry["attempt"].text)
        }) {
          task = "a later change to “" + earlier["title"].text + "”"
        }
        if brief {
          return seen.insert("unfinished:" + task).inserted
            ? "Couldn’t finish " + task + "." : nil
        }
        let reason = entry["error"].text.components(separatedBy: Self.repeatRefused)[0]
        return "Couldn’t finish " + task + ". " + reason
      case "table_change":
        return entry["title"].text
          + (index == undoable
            ? (changeCalls > 1
              ? "" : changeCount > 1 ? " You can undo these changes." : " You can undo this.")
            : "")
      case "tool": return "Saved tool “" + title + "”."
      case "draft": return "Saved draft [" + title + "](sevra://item/" + id + ")."
      case "native_app":
        return "Saved native app “" + title + "” after " + qualifier
          + (qualifier == "1" ? " synthetic check." : " synthetic checks.")
          + " Review table access and enable this version to use it."
      case "space": return "Saved space “" + title + "”."
      case "space_edit": return "Updated space “" + title + "”."
      case "space_restore": return "Restored a saved layout for “" + title + "”."
      case "snapshot": return "Saved snapshot “" + title + "”."
      case "shortcut":
        if qualifier == "permanent" { return "Home already has a permanent shortcut." }
        return qualifier == "pinned"
          ? "Pinned the shortcut for “" + title + "”."
          : "Removed the shortcut for “" + title + "”."
      case "opened": return "Opened “" + title + "”."
      case "cancelled": return title
      default: return nil
      }
    }
    return lines.isEmpty ? nil : lines.joined(separator: "\n")
  }
}
