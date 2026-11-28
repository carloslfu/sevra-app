import Foundation
import SevraCore

extension NativeTools {
  package static let sqlDefinition = WorkbookToolDefinition(
    name: "sql",
    description:
      "Read and change workbook tables with SQLite SQL. Reads: any SELECT, with joins, WHERE, GROUP BY and arithmetic. Row changes: INSERT, UPDATE, DELETE, saved at once with Undo. Tables: CREATE TABLE, ALTER TABLE (ADD, RENAME or DROP COLUMN, RENAME TO) and DROP TABLE, which archives. A table keeps INTEGER PRIMARY KEY numbering, DEFAULT, NOT NULL and UNIQUE for later rows, and a computed column (total REAL AS (quantity * price)) follows its inputs. 'now' and CURRENT_DATE are the Mac's local time.",
    parameters: object(
      [
        "statements": .object([
          "type": .string("array"), "minItems": .number(1), "maxItems": .number(8),
          "items": .object(["type": .string("string")]),
          "description": .string("One SQL statement per entry, run in order."),
        ]),
        "draft": schema(
          "boolean",
          "Only when the user asks to review a change before it applies: saves UPDATEs as a proposal and changes nothing. Otherwise leave it out."),
        "tool": schema(
          "string",
          "The name of a saved SQL tool to run instead of statements, never sql. Leave it out when you send statements."),
        "undo": schema(
          "string", "Sent alone: undo everything an earlier sql call saved, by its undo value."),
        "values": .object([
          "type": .string("object"), "description": .string("The saved tool's inputs by name."),
        ]),
      ], required: []))
  package static let runDefinition = WorkbookToolDefinition(
    name: "run",
    description:
      "Run JavaScript for work one SQL statement cannot do: several dependent steps, a loop, or logic over rows. Write the body of an async function and return the result. Inside it: await sql(statement, {name: value}) returns a SELECT's rows as objects with numbers as numbers, or {changedRows} for a change, and :name in the statement takes the value, never a value joined into its text; await tool(name, {input: value}) runs a saved SQL tool the same way; await search(words); await read(id); today is the date as YYYY-MM-DD. Table changes are saved together when the script returns, with one Undo. A script that throws changes nothing. Or send tool and values to run a saved tool.",
    parameters: object(
      [
        "code": schema(
          "string",
          "The function body, such as: const rows = await sql('SELECT name, quantity FROM items'); return rows.filter(r => r.quantity < 5).length;"
        ),
        "tool": schema("string", "Run this saved tool instead of code."),
        "values": .object([
          "type": .string("object"), "description": .string("The saved tool's inputs by name."),
        ]),
      ], required: []))
  package static let saveDefinition = WorkbookToolDefinition(
    name: "save",
    description:
      "Save a workbook tool the user wants to keep and run again, such as a report, a check or a form that adds rows: SQL statements that use each input as :name, or source, a script that reads inputs.name. Run it later with sql or run, tool=name and values.",
    parameters: object(
      [
        "kind": .object(["type": .string("string"), "enum": .array([.string("tool")])]),
        "name": schema("string", "Lower case with underscores, such as add_row."),
        "description": schema("string", "One sentence on what it does."),
        "inputs": .object([
          "type": .string("array"), "maxItems": .number(16),
          "items": .object([
            "type": .string("object"),
            "properties": .object([
              "name": .object(["type": .string("string")]),
              "type": .object([
                "type": .string("string"),
                "enum": .array(["text", "number", "boolean", "date"].map(Value.string)),
              ]),
              "required": .object([
                "type": .string("boolean"),
                "description": .string(
                  "false when the input may be left empty, such as an optional note. Its :name is then NULL. Default true."),
              ]),
            ]),
            "required": .array([.string("name"), .string("type")]),
          ]),
        ]),
        "statements": .object([
          "type": .string("array"), "minItems": .number(1), "maxItems": .number(8),
          "items": .object(["type": .string("string")]),
        ]),
        "source": schema(
          "string",
          "Instead of statements: the body of an async function, as for run, that reads inputs.name and returns its result."),
      ], required: ["kind", "name", "description"]))

  package static func referenceDefinitions(
    itemReferenceIDs: [String] = [], historyReferenceIDs: [String]? = nil,
    toolScope: InferenceToolScope = .all, documentCopyIDs: [String]? = nil,
    nativeAppAuthoring: Bool = true, reviewContract: Value = .null, conversationInput: Bool = false,
    visualCaptureIDs: [String] = [], display: Bool = false
  ) throws
    -> [WorkbookToolDefinition]
  {
    if toolScope == .nativeAppReview { return [NativeAppReview.definition] }
    if toolScope == .nativeActionReview {
      return [NativeAppReview.actionDefinition(reviewContract)]
    }
    if toolScope == .excelPlan {
      return [
        ExcelConversionAgent.readDefinition, NativeTools.excelEvidenceDefinition,
        ExcelConversionAgent.definition,
      ]
    }
    if toolScope.specialized { return excelDefinitions(toolScope) }
    let ids = try ItemReferenceCandidates.normalized(itemReferenceIDs)
    let copies = try documentCopyIDs.map(DocumentCopyCandidates.normalized)
    // A scope that only reads offers only the actions that only read. What the model is shown
    // is the same in every chat scope, so every chat turn starts with the one prepared header.
    return GeneralTools.definitions(
      operations: toolScope.workspaceOperations.map(\.name),
      apps: display || nativeAppAuthoring,
      ask: display || toolScope.allows("request_input", conversationInput: conversationInput)
        ? inputDefinition : nil, readOnly: !toolScope.changes, items: ids,
      messages: historyReferenceIDs, display: display,
      copies: copies, answersWorkflow: toolScope == .workflowAnswer
    ).map { definition in
      guard definition.name == "finish", !visualCaptureIDs.isEmpty else { return definition }
      var parameters = definition.parameters.object
      var properties = definition.parameters["properties"].object
      properties["visuals"] = .object([
        "type": .string("array"), "maxItems": .number(2),
        "description": .string("Inspected visual capture receipt IDs from this run."),
        "items": .object([
          "type": .string("string"), "enum": .array(visualCaptureIDs.map(Value.string)),
        ]),
      ])
      parameters["properties"] = .object(properties)
      return .init(
        name: definition.name, description: definition.description,
        parameters: .object(parameters))
    }
  }

  /// An Excel conversion stage's own tools.
  private static func excelDefinitions(_ toolScope: InferenceToolScope) -> [WorkbookToolDefinition] {
    (definitions + [excelEvidenceDefinition, excelBehaviorDefinition]).map { definition in
      guard definition.name == "save_native_app", toolScope != .excelCalculation else {
        return definition
      }
      var parameters = definition.parameters.object
      var properties = definition.parameters["properties"].object
      properties.removeValue(forKey: "id")
      properties.removeValue(forKey: "expectedVersion")
      var package = properties["package"]!.object
      var fields = package["properties"]!.object
      if toolScope == .excelBuild {
        fields["excelBehavior"] = excelBehaviorSchema
      } else {
        fields.removeValue(forKey: "excelBehavior")
      }
      fields["datasets"] = .object([
        "type": .string("object"),
        "additionalProperties": NativeTools.object(
          ["writable": .object(["type": .string("boolean")])], required: ["writable"]),
        "description": .string(
          "Use every supplied short alias (sheet1, sheet2, …), each with only writable:true or false. The HOST fills in datasetID, title and exact columns. Do not supply them."
        ),
      ])
      package["properties"] = .object(fields)
      properties["package"] = .object(package)
      parameters["properties"] = .object(properties)
      parameters["required"] = .array(
        Array(
          Set(parameters["required"]?.array.map(\.text) ?? [])
            .union(["fixtures"])
        ).sorted().map(Value.string))
      return .init(
        name: definition.name,
        description: (toolScope == .excelInterface
          ? "Author the interface and shared record actions only. Calculation behavior is host-owned in this stage; do not supply excelBehavior or reimplement working formulas. "
          : "")
          + "Save this Excel conversion's native workspace. Omit package.excelBehavior to reuse the last host-matched calculation draft from this request, or supply a replacement explicitly. Calculation drafts survive later UI/test/review failures; failed compare_excel_behavior calls clear them. The host supplies app identity, version and exact table bindings. package.datasets is only {sheet1:{writable:true/false},...}. Use all supplied aliases; do not supply datasetID/title/columns inside bindings or id/expectedVersion. Tests use synthetic fixtures, never imported rows. Include fixture rows before selecting/editing them. Failed checks save no app; fix the error and resubmit.",
        parameters: .object(parameters))
    }
  }

  /// The same maintained declarations feed both backend boundaries.
  package static func serializedDefinitions(
    toolScope: InferenceToolScope = .all, itemReferenceIDs: [String] = [],
    historyReferenceIDs: [String]? = nil, documentCopyIDs: [String]? = nil,
    nativeAppAuthoring: Bool = true, reviewContract: Value = .null, conversationInput: Bool = false,
    visualCaptureIDs: [String] = [], display: Bool = false
  ) throws -> Data {
    let definitions = try referenceDefinitions(
      itemReferenceIDs: itemReferenceIDs, historyReferenceIDs: historyReferenceIDs,
      toolScope: toolScope, documentCopyIDs: documentCopyIDs,
      nativeAppAuthoring: nativeAppAuthoring,
      reviewContract: reviewContract, conversationInput: conversationInput,
      visualCaptureIDs: visualCaptureIDs, display: display
    )
    .filter {
      toolScope.specialized
        ? toolScope.allows($0.name, conversationInput: conversationInput)
        : display || GeneralTools.allowed($0.name, in: toolScope, conversationInput: conversationInput)
    }
    let values: [[String: Any]] = try definitions.map {
      [
        "type": "function",
        "function": [
          "name": $0.name, "description": $0.description,
          "parameters": try JSONSerialization.jsonObject(with: Data(try $0.parameters.json().utf8)),
        ],
      ]
    }
    return try JSONSerialization.data(
      withJSONObject: values, options: [.sortedKeys, .withoutEscapingSlashes])
  }
}
