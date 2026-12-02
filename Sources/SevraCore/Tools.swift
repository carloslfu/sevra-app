import CryptoKit
import Foundation

public func encoded<T: Encodable>(_ value: T) throws -> Value {
  try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
}
public struct WorkbookTools {
  public let workbook: Workbook
  public let runID: String
  public let cancellation: Cancellation
  public let requestSourceID: String?
  public let conversation: String
  public let readOnly: Bool
  public let excelConversion: ExcelConversionBuild?
  /// Chat sets this: a sql call, script or saved tool the model runs that empties or removes a
  /// table, or changes most of its rows, saves nothing and returns status
  /// confirmation_required with a preview for the person. A view's button is the person's own
  /// action and runs without it.
  public var confirmsLargeChanges = false
  /// What this request has deleted and overwritten so far, shared by every copy of these tools,
  /// so the confirmation counts a table's changes across calls.
  public var changeTally = ChatChangeTally()
  private var largeChanges: ChatChangeTally? { confirmsLargeChanges ? changeTally : nil }
  /// When the request started, the moment its Now line names. A view's query or a saved tool
  /// that compares with today written out, or with now to the minute, is saved with 'now'
  /// in its place, matched against this moment and the save's own.
  public var requestNow: Date?
  private var nowMoments: [Date] { [requestNow, Date()].compactMap { $0 } }
  /// The person's own message. A date or time they wrote out themselves is the fixed value
  /// they asked for, and stays as written.
  public var requestText = ""
  /// Who is calling when no chat request is: an outside AI agent over MCP names itself here,
  /// so its changes are recorded as an AI's.
  public var outsideActor: ChangeActor?
  package static let guides: [String: String] = [
    "view": """
      A view is a saved page of up to 16 components. save with view: {title, definition: {version: 1, components}}. Every component has a short id of its own, a type and a visible title, and the fields its type uses. Saving a view does not open it.
      A component's fields are written in this order, each only when its type uses it: \(SpaceDefinition.componentFieldOrder.joined(separator: ", ")). A field you have passed cannot be written later.
      table: datasetID, a table's id from SELECT name, id FROM tables.
      query: to show only some rows or a number over some, such as rows past their date, values over a limit, this month's total or the last 7 days, give a table, chart or metric query: one SELECT over the tables, with the names, functions and local dates of sql, such as SELECT name, amount, due FROM items WHERE status = 'open' AND due < date('now'). The view runs it again whenever the workbook changes. With query, datasetID is optional, and x and y name the query's result columns. Never filter by hand or save the rows as a new table.
      chart: datasetID, chartStyle, x and y, in that order. chartStyle is bar or line, and bar when left out. x and y are column ids of that table from SELECT table_name, name, id FROM columns: x the categories, y a number. The chart adds up y for each x itself.
      metric: one number from a table, such as a count or a total: datasetID, aggregation, unit and y, in that order. aggregation is SUM, AVERAGE, MIN, MAX or COUNT, and SUM when left out. unit only when the request or the evidence states one. y is the column it reads; COUNT counts the rows and needs no y.
      button: runs a saved tool when pressed: size, definitionBinding and arguments, in that order. definitionBinding is {tool: the tool's name}. arguments holds the values of inputs the button always uses; leave out each input the person picks when pressing, such as which row it is for, and the button shows a field for it. One button serves the whole view, not one per row. A button runs only a saved tool, so when no saved tool does what it should do, save one first with save {tool}, then bind the button to it: the tool's statements are what a press does, such as an INSERT, an UPDATE or a DELETE. A button shows only what its last press returned: to keep what its tool records in view, such as a count or a total, add a metric or a table of that table.
      size: small, medium or large, and medium when left out. It comes right after title. It sets how large a \(SpaceDefinition.sizedTypes.dropLast().joined(separator: ", ")) or \(SpaceDefinition.sizedTypes.last!) is drawn; a visual takes it only when it is a chart.
      document, asset: itemID, the exact ID of that document or file.
      text: text, its content. search: query, its words.
      app: spaceID, the saved app's exact ID. To show one declared view of the app, add viewID and its viewVersion.
      comparison: children, two or three components side by side. To add a column to a saved comparison, insert with beforeID set to one of its children.
      form, calculation, query: read kind=definition with ref set to the saved definition's ID, copy the nativeComponent it returns and fill its arguments. Keep its definitionBinding. A result lists fields by name, so write them in the component order above, not as the result lists them.
      Example: {title: "Overview", definition: {version: 1, components: [{id: "table1", type: "table", title: "Items", datasetID: the table's id}, {id: "chart1", type: "chart", title: "Amount by category", datasetID: the table's id, x: "category", y: "amount"}]}}.
      To change a saved view, read kind=view with ref set to its id for its components and version (read kind=views lists every view), then run action view.edit with {id, expectedVersion, edits}. Home is the saved view with id home. A request to change this view, the one open (Active space ID in the request), or a named one, is view.edit on that view, such as "make it a bar chart" or "make this look nicer"; save a new view only when the user asks for one. The edits:
      add: {operation: "insert", at: "first" or "last", component}, or beforeID: an id in place of at.
      change a component: {operation: "replace", componentID, component} with the same id, type and title and only the fields that change, such as chartStyle: "bar"; the others keep their values, and null clears one. A new type needs the whole component. Never insert a component again to change it.
      take one out: {operation: "remove", componentID}. Move: {operation: "move", componentID, at or beforeID}. Relabel one: {operation: "title", componentID, title}. Change a text component's text: {operation: "text", componentID, text}. Rename the view: {operation: "rename", title}.
      Name tables by their title, such as Items, in component titles and the answer, never by their sql names.
      A title says exactly what its component shows. For a period, such as Total this month, give the component a query that keeps only that period. A metric of a quantity, such as glasses, hours or amount, is the SUM of that column, not a COUNT of rows.
      A saved query stays current: write today as date('now') and this month as strftime('%Y-%m', 'now'), never as a date written out.
      Never add a total or summary row to a table's rows: show a total with a metric. A request to add a total to a view is an insert of a metric with aggregation SUM of that column next to its chart or table.
      A screen with its own logic, beyond tables, charts and buttons, is an app: read kind=app_guide.
      """,
  ]
  public static let readOnlyTools: Set<String> = [
    "history_search", "history_read", "tool_result", "search", "count_records", "archive_members",
    "read", "lineage", "datasets", "rows", "calculate", "spaces",
    "review_queue", "references", "space_history", "find_definitions", "read_definition",
    "definition_registry", "form_template", "workflow_template",
    "evaluate_definition", "native_app_sdk", "read_native_app", "workspace_actions",
    "preview_action", "workflow_activity", "read_workflow", "removed",
  ]
  public init(
    _ workbook: Workbook, runID: String = identifier(), cancellation: Cancellation = .init(),
    requestSourceID: String? = nil, conversation: String, readOnly: Bool = false,
    excelConversion: ExcelConversionBuild? = nil
  ) {
    self.workbook = workbook
    self.runID = runID
    self.cancellation = cancellation
    self.requestSourceID = requestSourceID
    self.conversation = conversation
    self.readOnly = readOnly
    self.excelConversion = excelConversion
  }
  /// The actions whose `id` is a table's.
  static let tableActions: Set<String> = [
    "table.schema", "table.history", "table.edit_schema", "table.restore_schema",
    "table.change_rows", "table.undo_rows", "file.export_table",
  ]
  /// The model may name a table where its id belongs, as sql names it or by its title. Each
  /// datasetID, and the id of a table action, becomes that table's id when one table has the
  /// name. Otherwise the call is refused with the tables listed.
  func resolvingTables(_ tool: String, _ arguments: Value) throws -> Value {
    func walk(_ value: Value) throws -> Value {
      switch value {
      case .object(var fields):
        for (key, field) in fields {
          if key == "datasetID", let text = field.string, !text.isEmpty {
            do {
              fields[key] = .string(try workbook.chatTableID(text))
            } catch let error as SevraError
              where error.message.hasPrefix("No table") && fields["query"]?.string?.isEmpty == false
            {
              // A component with a query reads its own tables, so a datasetID naming no table
              // is left out. Refused, a model made a copy table for that name.
              fields[key] = nil
            } catch let error as SevraError
              where error.message.hasPrefix("No table") && fields["type"] != nil
            {
              // Without a query the model made a copy table, which stops following its rows.
              throw SevraError(
                error.code,
                error.message
                  + " For a summary or total of a table, give the component a query, such as SELECT ... GROUP BY ..., rather than making a new table: a query follows the rows as they change.")
            }
          } else {
            fields[key] = try walk(field)
          }
        }
        return .object(fields)
      case .array(let items): return .array(try items.map(walk))
      default: return value
      }
    }
    guard case .object = arguments else { return arguments }
    var resolved = try walk(arguments)
    if tool == "workspace_action", let action = resolved["action"].string,
      Self.tableActions.contains(action), let id = resolved["arguments"]["id"].string, !id.isEmpty,
      case .object(var fields) = resolved, case .object(var inner) = resolved["arguments"]
    {
      inner["id"] = .string(try workbook.chatTableID(id))
      fields["arguments"] = .object(inner)
      resolved = .object(fields)
    }
    return resolved
  }
  public func operationToken(_ tool: String, _ arguments: Value) throws -> String {
    try Self.operationToken(runID: runID, tool, arguments)
  }
  /// A call's identity within its run, the same for a retry with the same arguments.
  public static func operationToken(runID: String, _ tool: String, _ arguments: Value) throws
    -> String
  {
    runID + "-"
      + SHA256.hash(data: Data((tool + (try arguments.json())).utf8))
      .prefix(12).map { String(format: "%02x", $0) }.joined()
  }
  public func execute(
    _ tool: String, _ a: Value, receiptID: String? = nil, nativeAppCheck: Value? = nil,
    inspectionOnly: Bool = false
  ) throws -> Value {
    let model = try workbook.synchronized {
      try workbook.db.scalar("SELECT model FROM agent_runs WHERE id=?", [.string(runID)]).string
    }
    let actor =
      model.map {
        ChangeActor.ai(
          "WorkbookTools", model: $0,
          policy: tool == "save_native_app"
            ? "native-app-authoring-v1"
            : ["workspace_action", "sql", "run"].contains(tool)
              ? "chat-workspace-actions-v1" : "workbook-tools-draft-policy-v1")
      } ?? outsideActor ?? .programmatic("WorkbookTools")
    return try ChangeAttribution.$actor.withValue(actor) {
      try executeAttributed(
        tool, a, receiptID: receiptID, nativeAppCheck: nativeAppCheck,
        inspectionOnly: inspectionOnly)
    }
  }
  private func executeAttributed(
    _ tool: String, _ given: Value, receiptID: String?, nativeAppCheck: Value?,
    inspectionOnly: Bool = false
  ) throws -> Value {
    try cancellation.check()
    let a = try resolvingTables(tool, given)
    if let build = excelConversion {
      try workbook.validateExcelConversionBuild(build)
      try require(
        [
          "native_app_sdk", "read_native_app", "datasets", "rows", "calculate", "save_native_app",
          "inspect_excel_evidence", "compare_excel_behavior", "tool_result",
        ]
        .contains(tool),
        "excel_scope",
        "This build can only inspect its imported tables and save its checked native workspace.")
      if tool == "rows" {
        try require(
          build.tables.contains { $0.id == (a["datasetID"].string ?? a["id"].text) },
          "excel_scope", "Only this import's tables can be read during conversion.")
      }
      if tool == "read_native_app" {
        try require(
          workbook.spaceTarget(a["id"].text, cancellation: cancellation).id == build.conversionID,
          "excel_scope", "Only this conversion's existing app can be read.")
      }
      if tool == "tool_result" {
        let call = try workbook.toolCall(a["id"].text, conversation: conversation)
        try require(
          call["run_id"].text == runID, "excel_scope",
          "This conversion can read only tool results from its current build request.")
      }
    }
    try require(
      !readOnly || Self.readOnlyTools.contains(tool)
        || ["workspace_action", "sql", "run", "guide"].contains(tool),
      "read_only_request",
      "The current request explicitly forbids changes. Read evidence and answer; do not create a draft, proposal, space, copy or import."
    )
    func string(_ key: String) throws -> String {
      guard let v = a[key].string, !v.isEmpty else {
        throw SevraError("arguments", "Missing string argument: \(key)")
      }
      return v
    }
    // A copy belongs to one exact source version, so as an input it means that version.
    let inputs = Array(
      Set(
        try a["inputs"].array.compactMap(\.string).map { id in
          guard id.hasPrefix("copy:") else { return id }
          return try workbook.documentCopyChoice(
            id, runID: runID, conversation: conversation, cancellation: cancellation
          ).sourceVersionID
        } + (requestSourceID.map { [$0] } ?? []))
    ).sorted()
    let token = try operationToken(tool, a)
    if Self.applicationTools.contains(tool) {
      return try executeApplicationTool(tool, a, receiptID: receiptID)
    }
    switch tool {
    case "workspace_actions": return try ChatOperations.catalog(a["domain"].string)
    case "workspace_action":
      let done = try executeChatOperation(string("action"), arguments: a["arguments"])
      if a["action"].string == "table.undo_sql", let token = a["arguments"]["token"].string {
        changeTally.forget(token)
      }
      return done
    case "history_search":
      return try workbook.searchHistory(
        string("query"), conversation: conversation,
        cursor: a["cursor"].string, limit: 8, beforeMessage: workbook.runRequestMessage(runID),
        cancellation: cancellation)
    case "history_read":
      let evidence: Value
      do {
        evidence = try workbook.readHistoryEvidence(
          string("id"), conversation: conversation,
          beforeMessage: workbook.runRequestMessage(runID))
      } catch let error as SevraError where ["message", "history_scope"].contains(error.code) {
        guard
          let stopped = try workbook.unreadStoppedRequest(
            conversation: conversation, runID: runID)
        else { throw error }
        throw SevraError(
          error.code, error.message + " The stopped request's messageID is \(stopped).")
      }
      guard
        let progress = try workbook.stoppedRequestProgress(
          message: string("id"), conversation: conversation, runID: runID)
      else { return evidence }
      var fields = evidence.object
      fields["stoppedRequest"] = progress
      return .object(fields)
    case "tool_result":
      if a["path"] != .null {
        guard case .array(let path) = a["path"], path.allSatisfy({ $0.string != nil }) else {
          throw SevraError(
            "result_path", "A result path must be an array of exact string keys or indexes.")
        }
      }
      return try workbook.toolResultPage(
        string("id"), conversation: conversation,
        path: a["path"].array.compactMap(\.string), offset: a["offset"].int ?? 0,
        rawJSON: a["rawJSON"] == .bool(true),
        cancellation: cancellation)
    case "search":
      return try searchEvidence(string("query"), arguments: a)
    case "references": return try referenceEvidence(a)
    case "count_records": return try workbook.countRecords(a, cancellation: cancellation)
    case "archive_members":
      return try encoded(workbook.archiveMembers(string("id"), cancellation: cancellation))
    case "include_archive_members":
      return try encoded(
        workbook.includeArchiveMembers(
          string("id"), paths: a["paths"].array.compactMap(\.string), cancellation: cancellation))
    case "read":
      let chunkLimit = a["chunkLimit"].int ?? 2
      let offset = a["offset"].int ?? 0
      try require((1...8).contains(chunkLimit), "arguments", "Read one to eight source chunks.")
      try require(
        offset >= 0 && offset <= Int.max - 9, "arguments", "Choose a valid source chunk page.")
      return try workbook.synchronized {
        try workbook.db.readTransaction {
          let item = try readableItem(string("id"))
          let current: Item?
          do { current = try readableItem(item.logicalID) } catch let error as SevraError
            where error.code == "item_scope"
          { current = nil }
          let page = try workbook.readChunks(item.id, offset: offset, limit: chunkLimit + 1)
          var info = try encoded(item).object
          info["text"] = .string(String(item.text.prefix(1000)))
          info["data"] =
            item.data.text.utf8.count < 12000
            ? item.data : .string("Structured value exceeds read budget; use table rows.")
          func assembled(_ chunks: [Value]) throws -> Value {
            let hasMore = page.count > chunks.count
            var fields: [String: Value] = [
              "item": .object(info),
              "isCurrentVersion": .bool(item.id == current?.id),
              "currentVersion": current.map { current in
                .object([
                  "id": .string(current.id), "title": .string(current.title),
                  "status": .string(current.status), "meaning": .string(current.meaning),
                ])
              } ?? .null,
              "snapshotRevision": .number(Double(try workbook.revision())),
              "references": item.kind == "request"
                ? .null : try referenceEvidence(.object(["id": .string(item.id)])),
              "notice": .string(
                "The item is the exact requested version. When it is historical, read currentVersion.id for current facts or acceptance; do not present historical status as current. A null currentVersion means the latest head is outside this read scope, not that it is absent. Use item.status for this version and currentVersion.status for its latest head."
              ),
              "chunks": .array(chunks),
              "chunkPage": .object([
                "offset": .number(Double(offset)), "count": .number(Double(chunks.count)),
                "hasMore": .bool(hasMore),
                "nextOffset": hasMore ? .number(Double(offset + chunks.count)) : .null,
              ]),
              "extraction": try workbook.extractionStatus(item.id),
            ]
            if offset == 0, item.assetID != nil, item.id == current?.id {
              fields["requestEvidence"] = try relatedOriginals(
                excluding: item.id,
                spent: try Value.object(fields).json().utf8.count)
            }
            let result: Value = .object(fields)
            return try receiptID.map {
              try DocumentCopyChoices.adding(
                to: result, receiptID: $0, offset: a["copyOffset"].int ?? 0,
                cancellation: cancellation)
            } ?? result
          }
          // A result past its limit is paged and loses every chunk to a descriptor, and their
          // copy IDs with them. Wide text fits fewer chunks, so keep what fits and page the rest.
          var chunks = Array(page.prefix(chunkLimit))
          var result = try assembled(chunks)
          while chunks.count > 1, try result.json().utf8.count > ToolResultProjection.byteLimit {
            chunks.removeLast()
            result = try assembled(chunks)
          }
          return result
        }
      }
    case "lineage": return try scopedLineage(string("id"))
    case "save":
      // The general chat tools' save. Its first kind is a workbook tool.
      try require(
        a["kind"] == .string("tool"), "arguments",
        "Choose a kind for save: tool, document, view, app, record, definition, template or result."
      )
      var statements = a["statements"].array.compactMap(\.string)
      try require(
        statements.count == a["statements"].array.count, "arguments",
        "statements is a list of SQL strings.")
      try require(
        (a["source"].string == nil) != statements.isEmpty, "arguments",
        "A tool holds SQL statements or a JavaScript source, one of the two.")
      // A tool runs on later days, such as a check an automation watches: a comparison with
      // today written out would stop matching tomorrow.
      var written: [String] = []
      for index in statements.indices {
        let rewritten = CurrentDateLiterals.rewrite(statements[index], now: nowMoments, personWrote: requestText)
        statements[index] = rewritten.text
        written += rewritten.written
      }
      let savedTool = try workbook.chatSaveTool(
        name: string("name"), description: a["description"].text,
        inputs: a["inputs"].array.map {
          let type = $0["type"].text
          return ($0["name"].text, type == "number" ? "decimal" : type.isEmpty ? "text" : type)
        },
        optional: Set(a["inputs"].array.filter { $0["required"] == .bool(false) }.map(\.["name"].text)),
        statements: statements, source: a["source"].string, token: "save-" + (receiptID ?? token),
        requestSourceID: requestSourceID, cancellation: cancellation)
      guard !written.isEmpty, case .object(var fields) = savedTool else { return savedTool }
      fields["notice"] = .string(
        CurrentDateLiterals.notice(written) + " " + (fields["notice"]?.text ?? ""))
      return .object(fields)
    case "guide":
      // Short how-to texts the general tools read on demand.
      guard let text = Self.guides[a["name"].text] else {
        throw SevraError("arguments", "No guide has that name.")
      }
      return .object(["guide": .string(text)])
    case "run":
      // The general chat tools' code tool: one script in the sandbox, or one named action.
      if let action = a["action"].string {
        try require(
          a.object["code"] == nil, "arguments", "Send either code or one action with its arguments.")
        return try executeAttributed(
          "workspace_action",
          .object(["action": .string(action), "arguments": a.object["arguments"] ?? .object([:])]),
          receiptID: receiptID, nativeAppCheck: nativeAppCheck, inspectionOnly: inspectionOnly)
      }
      let unchanging = readOnly || inspectionOnly
      if let name = a["tool"].string {
        // A saved tool by name: a script runs here, SQL statements through sql.
        try require(
          a.object["code"] == nil, "arguments", "Send either code or a saved tool with its values.")
        return try runSavedTool(
          name, values: a["values"].object, readOnly: unchanging, token: receiptID ?? token,
          confirmLarge: largeChanges)
      }
      try require(
        a.object["values"] == nil, "arguments", "values belong to a saved tool, with tool beside them.")
      return try runScript(
        string("code"), inputs: [:], readOnly: unchanging, token: receiptID ?? token,
        confirmLarge: largeChanges)
    case "sql":
      // The general chat tools' table tool. It refuses changes itself when none are allowed.
      if let undo = a["undo"].string {
        try require(
          a.object.count == 1 && !readOnly && !inspectionOnly, "arguments",
          readOnly || inspectionOnly
            ? "This request cannot change the workbook." : "Send undo alone.")
        let undone = try workbook.chatSQLUndo(undo, cancellation: cancellation)
        changeTally.forget(undo)
        return undone
      }
      // A model can fill an unused tool field with an empty or placeholder name.
      if let name = a["tool"].string,
        !["", "none", "null", "nil"].contains(name.trimmingCharacters(in: .whitespaces).lowercased())
      {
        try require(
          a.object["statements"] == nil && a["draft"] != .bool(true), "arguments",
          // Fields are written in name order, so a model that wrote statements first can no
          // longer add draft and reaches for tool. Say the order, or it repeats the call.
          "Nothing ran. tool names a saved tool, so leave it out when you send statements. A call's fields are written in this order: draft, then statements. When the user asks to review first, start the call with draft: true and then give statements; otherwise send statements alone. A saved tool is sent as tool with its values.")
        return try workbook.chatRunTool(
          name: name, values: a["values"].object, readOnly: readOnly || inspectionOnly,
          token: "sql-" + (receiptID ?? token), requestSourceID: requestSourceID,
          confirmLarge: largeChanges, cancellation: cancellation)
      }
      try require(
        a["values"].object.isEmpty, "arguments",
        "values belong to a saved tool. For a draft, set draft to true beside statements.")
      let statements = a["statements"].array.compactMap(\.string)
      try require(
        statements.count == a["statements"].array.count, "arguments",
        "statements is a list of SQL strings.")
      return try workbook.chatSQL(
        statements: statements, readOnly: readOnly || inspectionOnly,
        draft: a["draft"] == .bool(true), token: "sql-" + (receiptID ?? token),
        requestSourceID: requestSourceID, confirmLarge: largeChanges,
        holdsSummaryCopies: true, cancellation: cancellation)
    case "datasets":
      return try encoded(
        excelConversion.map { try $0.tables.map { try workbook.dataset($0.id) } }
          ?? workbook.datasets())
    case "rows":
      let table = try workbook.dataset(a["datasetID"].string ?? string("id"))
      let rows = try workbook.rows(table.id, offset: a["offset"].int ?? 0, limit: 100)
      let formulas = try workbook.synchronized {
        try workbook.sheetFormulaPage(table.id, rows: rows)
      }
      var page: [String: Value] = [
        "dataset": try encoded(table),
        "rows": .array(
          try rows.map {
            var row: [String: Value] = [
              "id": .string($0.id),
              "values": .object(workbook.calculatedValues($0, columns: table.columns)),
            ]
            if let cells = formulas?.cells[$0.logicalID] {
              row["excelFormulas"] = try encoded(cells)
            }
            return .object(row)
          }),
      ]
      if let report = formulas?.report { page["excelFormulas"] = try encoded(report) }
      return .object(page)
    case "calculate":
      return .object([
        "result": .string(try Numbers.calculate(string("expression"), values: a["values"].object)),
        "arithmetic": .string("decimal"),
      ])
    case "review_queue":
      return try encoded(
        workbook.reviewQueue(cursor: a["cursor"].string, cancellation: cancellation))
    case "open_reviews":
      return .object([
        "status": .string("resolved"),
        "notice": .string("Only the owning live window can confirm that the review list opened."),
      ])
    case "inspect_excel_evidence", "compare_excel_behavior":
      guard let build = excelConversion else {
        throw SevraError("excel_scope", "Use the active Excel import.")
      }
      if tool == "inspect_excel_evidence" {
        try require(
          Set(a.object.keys).isSubset(of: ["part", "offset"])
            && (a["part"] == .null || a["part"].string != nil)
            && (a["offset"] == .null || a["offset"].int != nil), "excel_evidence",
          "Invalid evidence arguments.")
        return try workbook.readExcelEvidence(
          build.conversionID, part: a["part"].string,
          offset: a["offset"].int ?? 0, cancellation: cancellation)
      }
      let behavior = try decodeDescriptor(ExcelBehavior.self, from: a["behavior"], named: "behavior")
      return try workbook.compareExcelBehavior(
        behavior, conversionID: build.conversionID, cancellation: cancellation)
    case "native_app_sdk":
      return .object([
        "sdkVersion": .number(1),
        "guide": .string(
          try excelConversion.map {
            try NativeAppAuthoring.excelGuide($0, workbook: workbook, detailed: true)
          }
            ?? NativeAppAuthoring.guide),
      ])
    case "read_native_app":
      let target: SpaceTarget
      do {
        target = try workbook.spaceTarget(string("id"), cancellation: cancellation)
      } catch let error as SevraError where error.code == "space_not_found" {
        throw SevraError(
          "app_not_found",
          "No saved app or space has that exact name. A failed build saves no app. If the current request asks to create or finish this native app, use native_app_sdk then save_native_app without id or expectedVersion. Do not use save_space for programmable controls. Inspect spaces if the intended name is uncertain."
        )
      }
      let space = try workbook.space(target.id)
      try require(
        space.definition.app != nil, "app_package", "This space is not a programmable app.")
      return .object([
        "id": .string(space.id), "version": .number(Double(space.version)),
        "package": try encoded(space.definition.app!),
        "guide": .string(NativeAppAuthoring.guide),
      ])
    case "save_native_app":
      return try NativeAppAuthoring.save(a, checkResult: nativeAppCheck, tools: self)
    case "removed": return .array(try workbook.removedThings())
    case "spaces":
      func shown(_ space: Space) throws -> Value {
        var fields = try encoded(space).object
        // A chart shows its style even when it is the default. Read without it, a model asked
        // for a line chart copied the chart as read and never wrote the field that changes.
        if var definition = fields["definition"]?.object,
          case .array(let components) = definition["components"] ?? .null
        {
          definition["components"] = .array(
            components.map { component in
              guard component["type"] == .string("chart"), component["chartStyle"] == .null
              else { return component }
              var styled = component.object
              styled["chartStyle"] = .string("bar")
              return .object(styled)
            })
          fields["definition"] = .object(definition)
        }
        if let app = space.definition.app {
          fields["definition"] = .object([
            "version": .number(1),
            "app": .object([
              "name": .string(app.name), "digest": .string(app.digest),
              "notice": .string(
                "Programmable app. Use read_native_app, then save_native_app to edit. Fixed-layout edit_space is not supported."
              ),
            ]),
          ])
        }
        return .object(fields)
      }
      let spaces = try workbook.spaces()
      // One view, by its id, carries what an edit needs: its components and its version.
      if let id = a["id"].string {
        guard let space = spaces.first(where: { $0.id == id }) else {
          throw SevraError(
            "view",
            "No saved view has the id \(id). Saved views: "
              + spaces.map { "\($0.title) (\($0.id))" }.joined(separator: ", ") + ".")
        }
        return try shown(space)
      }
      return .array(try spaces.map(shown))
    case "open_automation":
      let automation = try workbook.automationTarget(string("target"))
      return .object([
        "id": .string(automation.id), "title": .string(automation.title),
        "status": .string("resolved"),
      ])
    case "open_space":
      return .object([
        "target": try encoded(workbook.spaceTarget(string("target"), cancellation: cancellation)),
        "status": .string("resolved"),
        "notice": .string(
          "Target resolved. Only the owning live window can confirm that it opened."),
      ])
    case "set_space_pinned":
      guard case .bool(let pinned) = a["pinned"] else {
        throw SevraError("arguments", "Choose whether the shortcut should be pinned.")
      }
      let target = try workbook.spaceTarget(string("target"), cancellation: cancellation)
      _ = try workbook.updateSpaceNavigation([.pin(target.id, pinned)])
      return .object([
        "spaceID": .string(target.id), "title": .string(target.title),
        "pinned": .bool(target.id != "home" && pinned),
        "notice": .string(
          target.id == "home"
            ? "Home already has a permanent shortcut."
            : "Navigation preference saved. No snapshot or business change was created."),
      ])
    case "pin_space":
      try require(
        workbook.space(string("id")).definition.app == nil, "app_edit",
        "A programmable app cannot become a fixed snapshot. Use set_space_pinned for a navigation shortcut, or read_native_app then save_native_app to edit its interface."
      )
      return .string(
        try workbook.pinSpace(
          string("id"), title: string("title"), token: token,
          cancellation: cancellation))
    case "space_history":
      return try encoded(workbook.spaceHistory(string("id"), before: a["beforeVersion"].int))
    case "edit_space":
      try require(
        workbook.space(string("id")).definition.app == nil, "app_edit",
        "This is a programmable native app. Read its source and current version with read_native_app, then use save_native_app with behavioral tests. edit_space only changes fixed layouts."
      )
      guard let version = a["expectedVersion"].int else {
        throw SevraError("arguments", "Read the current space version before editing.")
      }
      try refuseStrayVisuals(edits: a["edits"], path: "edits")
      var edits = try decodeDescriptor([SpaceEdit].self, from: a["edits"], named: "edits")
      // A model's replace names the fields it changes; the others keep their saved values.
      var leftOut: [String] = []
      for index in edits.indices {
        if edits[index].operation == "replace",
          case .object(let given) = a["edits"].array[index]["component"]
        {
          edits[index].fields = given.keys.sorted()
        }
        if let component = edits[index].component {
          leftOut += SpaceDefinition.leavingOutUnusedFields([component]).notices
        }
      }
      // A query that compares with today written out would go stale tomorrow.
      var written: [String] = []
      for index in edits.indices {
        guard var component = edits[index].component else { continue }
        var list = [component]
        let rewritten = CurrentDateLiterals.rewrite(&list, now: nowMoments, personWrote: requestText)
        if !rewritten.isEmpty {
          component = list[0]
          edits[index].component = component
          written += rewritten
        }
      }
      let saved = try workbook.editSpace(
        string("id"), expectedVersion: version, edits: edits, token: token)
      var result: [String: Value] = [
        "spaceID": .string(saved.id), "title": .string(saved.title),
        "version": .number(Double(saved.version)),
      ]
      let notices =
        leftOut + (written.isEmpty ? [] : [CurrentDateLiterals.notice(written)])
        + [
          try workbook.unshownButtonTablesNotice(
            saved.definition, spaceID: saved.id, version: saved.version)
        ].compactMap { $0 }
      if !notices.isEmpty { result["notice"] = .string(notices.joined(separator: " ")) }
      return .object(result)
    case "restore_space":
      guard let version = a["version"].int, let expected = a["expectedVersion"].int else {
        throw SevraError("arguments", "Choose an exact saved version and current base.")
      }
      let saved = try workbook.restoreSpace(
        string("id"), version: version, expectedVersion: expected, token: token)
      return .object([
        "spaceID": .string(saved.id), "title": .string(saved.title),
        "version": .number(Double(saved.version)),
      ])
    case "save_space":
      try refuseStrayVisuals(definition: a["definition"], path: "definition")
      var definition = try decodeDescriptor(
        SpaceDefinition.self, from: a["definition"], named: "definition")
      // A query that compares with today written out would go stale tomorrow.
      let written = CurrentDateLiterals.rewrite(&definition.components, now: nowMoments, personWrote: requestText)
      try require(
        definition.app == nil, "app_check",
        "Use save_native_app to check and save programmable source.")
      let title = try string("title")
      // A long request can lose sight of its opening step, and a retry rarely repeats the same
      // component IDs, so its operation token alone would leave a second copy of the view.
      if let existing = try workbook.spaces().first(where: {
        $0.id != token && $0.title.lowercased() == title.lowercased()
      }) {
        throw SevraError(
          "space_duplicate",
          "A space titled \(title) already exists. Do not save it again. "
            + (existing.definition.app == nil
              ? "To change it, run the action view.edit with {id: \"\(existing.id)\", expectedVersion: \(existing.version), edits}: {operation: \"replace\", componentID, component} changes a component, {operation: \"insert\", at: \"last\", component} adds one. Or continue with the remaining work."
              : "This is a programmable app. Use read_native_app with its exact name, then save_native_app with its ID and current version to change it.")
        )
      }
      let leftOut = SpaceDefinition.leavingOutUnusedFields(definition.components).notices
      let spaceID = try workbook.saveSpace(
        id: token, title: title, definition: definition, token: token)
      var result: [String: Value] = ["spaceID": .string(spaceID)]
      let notices =
        leftOut + (written.isEmpty ? [] : [CurrentDateLiterals.notice(written)])
        + [try workbook.unshownButtonTablesNotice(definition, spaceID: spaceID, version: 1)]
        .compactMap { $0 }
      if !notices.isEmpty { result["notice"] = .string(notices.joined(separator: " ")) }
      return .object(result)
    case "draft", "propose_record":
      // A late correction or retry would otherwise leave two drafts for one request to review.
      if tool == "draft" {
        let title = try string("title")
        try require(
          !(try workbook.savedAnotherDraft(titled: title, arguments: a, runID: runID)),
          "draft_duplicate",
          "A draft titled \(title) was already saved for this work. Do not save it again. Finish, and say plainly what it still needs."
        )
      }
      if tool == "draft", a["parts"] != .null {
        guard case .array(let parts) = a["parts"], !parts.isEmpty, parts.count <= 64 else {
          throw SevraError("document_parts", "Use one to 64 document parts.")
        }
        let resolved = try parts.map { part -> (part: DocumentPart, words: String?) in
          try require(
            Set(part.object.keys).isSubset(of: ["text", "copy"]), "document_parts",
            "Unknown document part field.")
          if let text = part["text"].string, part.object["copy"] == nil {
            return (.init(text: text), nil)
          }
          if let id = part["copy"].string, part.object["text"] == nil {
            let copy = try workbook.documentCopyChoice(
              id, runID: runID, conversation: conversation, cancellation: cancellation)
            return (.init(copy: copy.reference), copy.text)
          }
          throw SevraError("document_parts", "Each part is new prose or one original passage.")
        }
        return try encoded(
          workbook.saveComposedDraft(
            title: string("title"), parts: DocumentPart.placed(resolved, in: a["text"].text),
            inputs: inputs, runID: runID, conversation: conversation, token: token,
            cancellation: cancellation))
      }
      let item = try workbook.addItem(
        category: "record", kind: tool == "draft" ? "document" : string("kind"),
        title: string("title"), text: string("text"),
        data: a["data"] == .null ? .object([:]) : a["data"],
        meaning: a["meaning"].string ?? "estimate", status: "draft",
        inputs: inputs,
        transformation: "local-agent-v1; run=" + runID, token: token)
      return try encoded(item)
    default:
      // A name that is not a built-in tool may be one of the workbook's own saved tools.
      return try runSavedTool(
        tool, values: a.object, readOnly: readOnly || inspectionOnly, token: receiptID ?? token)
    }
  }

  /// One script in the sandbox. Its sql works on one private copy, search and read see the
  /// saved workbook, and the actions it queues run after its changes are saved.
  private func runScript(
    _ code: String, inputs: [String: Value], readOnly unchanging: Bool, token: String,
    confirmLarge: ChatChangeTally? = nil
  ) throws -> Value {
    try workbook.chatRun(
      code: code, readOnly: unchanging, token: "run-" + token,
      requestSourceID: requestSourceID, inputs: inputs, confirmLarge: confirmLarge,
      host: { method, arguments in
        switch method {
        case "search", "read":
          return try executeAttributed(
            method, arguments, receiptID: nil, nativeAppCheck: nil, inspectionOnly: true)
        case "check_action":
          let operation = try ChatOperations.validate(
            arguments["action"].text, arguments: arguments["arguments"], readOnly: unchanging)
          try require(
            !operation.host, "run",
            arguments["action"].text
              + " needs the app. Call it alone with run action, not inside code. Nothing was changed.")
          return .null
        default:
          return try executeChatOperation(
            arguments["action"].text, arguments: arguments["arguments"])
        }
      }, cancellation: cancellation)
  }

  /// A workbook tool by name, enabled on this Mac: its script, or its statements through sql.
  /// A view's button runs its tool here too.
  func runSavedTool(
    _ name: String, values: [String: Value], readOnly unchanging: Bool, token: String,
    confirmLarge: ChatChangeTally? = nil
  ) throws -> Value {
    let tool = try workbook.synchronized { try workbook.runnableTool(name) }
    return try runTool(
      tool, values: values, readOnly: unchanging, token: token, confirmLarge: confirmLarge)
  }

  /// A chat sql call or script the person confirmed, run as it was sent, as their change.
  /// `tool` is sql or run and `call` its arguments.
  public func runConfirmedChange(_ arguments: Value) throws -> Value {
    let tool = arguments["tool"].text
    try require(
      ["sql", "run"].contains(tool) && arguments["call"].object["action"] == nil
        && arguments["call"].object["undo"] == nil, "arguments",
      "Send tool, sql or run, and the call that waited for confirmation.")
    var tools = self
    // The person agreed to the change as it was described. Rows may have changed since: when
    // the same call would now do something else, nothing runs and they are told what.
    if let shown = arguments["shown"].string, !shown.isEmpty,
      !shown.contains("With the earlier changes in this request")
    {
      var check = self
      check.confirmsLargeChanges = true
      check.changeTally = ChatChangeTally()
      let now = try ChangeAttribution.$actor.withValue(.human("Sevra.chat-confirmation")) {
        try check.executeAttributed(
          tool, arguments["call"], receiptID: "confirmed-" + identifier(), nativeAppCheck: nil)
      }
      // A change that no longer needs asking ran just now, as any small change does.
      guard now["status"] == .string("confirmation_required") else { return now }
      try require(
        now["preview"].text == shown, "chat_approval_stale",
        "The table changed since you were asked, so nothing was changed. Now: "
          + now["preview"].text + " Ask again to go on.")
    }
    tools.confirmsLargeChanges = false
    return try ChangeAttribution.$actor.withValue(.human("Sevra.chat-confirmation")) {
      try tools.executeAttributed(
        tool, arguments["call"], receiptID: "confirmed-" + identifier(), nativeAppCheck: nil)
    }
  }

  func runTool(
    _ tool: Workbook.SavedTool, values: [String: Value], readOnly unchanging: Bool, token: String,
    confirmLarge: ChatChangeTally? = nil
  ) throws -> Value {
    guard tool.language == "javascript" else {
      return try workbook.chatRunTool(
        tool, values: values, readOnly: unchanging, token: "tool-" + token,
        requestSourceID: requestSourceID, confirmLarge: confirmLarge, cancellation: cancellation)
    }
    var result = try runScript(
      tool.source, inputs: workbook.toolInputs(tool, values), readOnly: unchanging, token: token,
      confirmLarge: confirmLarge
    ).object
    result["tool"] = .string(tool.signature)
    return .object(result)
  }
}
