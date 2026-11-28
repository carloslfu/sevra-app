import CoreFoundation
import Foundation
import SevraSplash
import SevraSplashText

/// Sevra's bounded, app-owned tool schema dialect. It preserves JSON Schema's
/// default open objects explicitly before Splash strict normalization. Workbook
/// rows and record data must not silently become empty closed objects.
/// Grammar layout follows pinned Splash server/tool_schema.py; see its retained
/// Apache-2.0 license in integration/licenses. Unsupported keywords fail setup.
public final class SplashToolPolicy {
  public enum Choice {
    case auto, required
    case named(String)
  }
  private let schemas: [String: [String: Any]]
  public let toolsJSON: Data
  public let grammar: String
  public let outputTools: [SplashOutputTool]
  private static let types: Set<String> = [
    "string", "integer", "number", "boolean", "object", "array", "null",
  ]
  private static let whitespace = #"[ \t\n\r]{0,64}"#
  static let messageModel = "<[200001]>"
  static let contentText = "<[200004]>"
  static let invokeToolJSON = "<[200049]>"
  static let endMessage = "<[200010]>"
  /// Inkling 2 opens its reasoning itself, and may go straight to its answer. Sevra's grammar
  /// has it reason first, always: the engine's reasoning budget counts from the reply's first
  /// token and ends the reasoning at the first `<|end_message|>`, which must be the reasoning's
  /// close. Upstream's rule is the same block, optional (`think?`).
  package static let thinkRule = "think: <[200001]> <[200008]> TEXT <[200010]> WS"
  /// The answer's text, in its frame (Splash's `_answer_text`).
  package static let textsRule = "texts: (<[200001]> <[200004]> TEXT <[200010]>)*"
  /// Text that spells neither a message's opening nor its close.
  package static let textRule =
    #"TEXT: /(?s:.*)/ & ~/(?s:.*)(<\|message_model\|>|<\|end_message\|>)(?s:.*)/"#

  /// Keep the entire response in one JSON parameter so its state-dependent
  /// alternatives remain constrained together by the native grammar.
  public static func interpretationResult(schemaJSON: Data) throws -> SplashToolPolicy
  {
    guard schemaJSON.count <= 256 * 1024,
      var schema = try JSONSerialization.jsonObject(with: schemaJSON) as? [String: Any]
    else { throw SplashError("Invalid interpretation response schema") }
    guard schema["type"] == nil || schema["type"] as? String == "object" else {
      throw SplashError("Interpretation responses must be objects")
    }
    schema["type"] = "object"
    let declaration: [[String: Any]] = [
      [
        "type": "function",
        "function": [
          "name": "interpretation_result",
          "description": "Return only the requested interpretation. No execution or acceptance.",
          "parameters": [
            "type": "object", "properties": ["result": schema],
            "required": ["result"], "additionalProperties": false,
          ],
        ],
      ]
    ]
    return try SplashToolPolicy(toolsJSON: json(declaration))
  }

  /// The grammar of an answer that is one JSON value of `schema` and calls no tool, as Splash
  /// 1.7.3's `json_grammar` for Inkling 2: the reasoning, then the JSON in the frame of the
  /// answer's text. The reasoning comes first, always, as in every Sevra grammar (`thinkRule`).
  /// `schema` is JSON text, whose property order the model follows.
  public static func answerGrammar(schema: String) throws -> String {
    guard schema.utf8.count <= 256 * 1024,
      (try? JSONSerialization.jsonObject(with: Data(schema.utf8))) is [String: Any],
      let open = schema.firstIndex(of: "{")
    else { throw SplashError("Invalid answer schema") }
    let guidance = "\"x-guidance\":" + String(
      decoding: try json(["lenient": true, "whitespace_pattern": whitespace]), as: UTF8.self)
    let rest = schema[schema.index(after: open)...]
    let compatible = "{" + guidance
      + (rest.trimmingCharacters(in: .whitespacesAndNewlines) == "}" ? "" : ",") + rest
    return [
      "%llguidance {}",
      "start: think \(messageModel) \(contentText) %json \(compatible) \(endMessage)",
      thinkRule, #"TEXT: /(?s:.*)/ & ~/(?s:.*)(<\|end_message\|>)(?s:.*)/"#,
      "WS: /\(whitespace)/",
    ].joined(separator: "\n") + "\n"
  }

  public init(toolsJSON: Data, choice: Choice = .required) throws {
    guard toolsJSON.count <= 2 * 1024 * 1024,
      let input = try JSONSerialization.jsonObject(with: toolsJSON) as? [[String: Any]],
      !input.isEmpty, input.count <= 128
    else { throw SplashError("Invalid workbook tool declarations") }
    var normalized: [[String: Any]] = []
    var schemas: [String: [String: Any]] = [:]
    var nodes = 0
    for tool in input {
      guard tool["type"] as? String == "function",
        let function = tool["function"] as? [String: Any],
        let name = function["name"] as? String, Self.validName(name), schemas[name] == nil,
        let description = function["description"] as? String,
        let schema = try Self.normalize(function["parameters"] as Any, depth: 0, nodes: &nodes)
          as? [String: Any],
        schema["type"] as? String == "object",
        let properties = schema["properties"] as? [String: Any],
        properties.count <= 128, properties.keys.allSatisfy(Self.validName),
        Self.closed(schema),
        Self.rootAlternatives(schema, within: properties)
      else { throw SplashError("Workbook tools require named closed root objects") }
      schemas[name] = schema
      normalized.append([
        "type": "function",
        "function": [
          "name": name, "description": description,
          "parameters": schema, "strict": true,
        ],
      ])
    }
    self.toolsJSON = try Self.json(normalized)
    let selected: [String]
    switch choice {
    case .named(let name):
      guard schemas[name] != nil else { throw SplashError("Required tool is unavailable") }
      selected = [name]
    default: selected = normalized.map { ($0["function"] as! [String: Any])["name"] as! String }
    }
    self.schemas = schemas.filter { selected.contains($0.key) }
    outputTools = try selected.map { name in
      let properties = schemas[name]!["properties"] as! [String: Any]
      var parameters: [String: Set<String>] = [:]
      for (key, schema) in properties {
        guard let node = schema as? [String: Any], let types = Self.typeNames(node), !types.isEmpty
        else {
          throw SplashError("Workbook parameters need explicit types")
        }
        parameters[key] = types
      }
      return SplashOutputTool(name: name, parameters: parameters)
    }
    var side: [[String: String]] = []
    var calls: [String] = []
    for (index, name) in selected.enumerated() {
      side.append([
        "name": "arguments_\(index)", "lark_grammar": try Self.arguments(schemas[name]!),
      ])
      // As Splash 1.7.3's tool_grammar for Inkling 2: the model's message named for the
      // function, then the template's object of the name and the arguments.
      let prefix = try Self.quote("{\"name\":" + Self.quote(name) + ",\"args\":")
      calls.append(
        "call_\(index): \(Self.messageModel) \(try Self.quote(name)) \(Self.invokeToolJSON) \(prefix) @arguments_\(index) \"}\" \(Self.endMessage)"
      )
    }
    let alternatives = "(" + selected.indices.map { "call_\($0)" }.joined(separator: " | ") + ")"
    let body: String
    if case .auto = choice {
      body = "texts (\(alternatives) WS)?"
    } else {
      // A call comes right after the reasoning, at its first token.
      body = "\(alternatives) WS"
    }
    var main = ["%llguidance {}", "start: think \(body)", Self.thinkRule, Self.textsRule]
    main += calls
    main += ["WS: /\(Self.whitespace)/", Self.textRule]
    side.insert(
      ["name": "tool_output", "lark_grammar": main.joined(separator: "\n") + "\n"], at: 0)
    let encoded = try Self.json(["grammars": side])
    guard encoded.count <= 8 * 1024 * 1024 else {
      throw SplashError("Workbook tool grammar exceeds its limit")
    }
    grammar = String(decoding: encoded, as: UTF8.self)
  }

  /// Values for the model template. Discoverable operation names are omitted
  /// here only. The grammar and terminal validation still use the exact enum.
  public func promptTools() throws -> [[String: any Sendable]] {
    func sendable(_ value: Any) throws -> any Sendable {
      if let value = value as? String { return value }
      if let value = value as? NSNumber {
        if CFGetTypeID(value) == CFBooleanGetTypeID() { return value.boolValue }
        if ["f", "d"].contains(String(cString: value.objCType)) { return value.doubleValue }
        return value.int64Value
      }
      if value is NSNull { return NSNull() }
      if let value = value as? [String: Any] { return try value.mapValues(sendable) }
      if let value = value as? [Any] { return try value.map(sendable) }
      throw SplashError("Unsupported workbook schema value")
    }
    var tools = try JSONSerialization.jsonObject(with: toolsJSON) as! [[String: Any]]
    if tools.contains(where: {
      ($0["function"] as? [String: Any])?["name"] as? String == "workspace_actions"
    }),
      let index = tools.firstIndex(where: {
        ($0["function"] as? [String: Any])?["name"] as? String == "workspace_action"
      }), var function = tools[index]["function"] as? [String: Any],
      var parameters = function["parameters"] as? [String: Any],
      var properties = parameters["properties"] as? [String: Any],
      var action = properties["action"] as? [String: Any]
    {
      action.removeValue(forKey: "enum")
      properties["action"] = action
      parameters["properties"] = properties
      function["parameters"] = parameters
      tools[index]["function"] = function
    }
    // Keep changing exact IDs in the grammar and final validator, outside
    // the reusable prompt prefix. Originals remain in the message context.
    let referenceFields: [String: Set<String>] = [
      "read": ["id"], "lineage": ["id"], "references": ["id"], "history_read": ["id"],
    ]
    for index in tools.indices {
      guard var function = tools[index]["function"] as? [String: Any],
        let name = function["name"] as? String,
        var parameters = function["parameters"] as? [String: Any],
        var properties = parameters["properties"] as? [String: Any]
      else { continue }
      // Alternative shapes only narrow the grammar. The prompt shows their union.
      parameters.removeValue(forKey: "anyOf")
      for key in referenceFields[name] ?? [] {
        if var field = properties[key] as? [String: Any] {
          field.removeValue(forKey: "enum")
          properties[key] = field
        }
      }
      if name == "finish" {
        for key in ["citations", "visuals"] {
          if var field = properties[key] as? [String: Any],
            var items = field["items"] as? [String: Any]
          {
            items.removeValue(forKey: "enum")
            field["items"] = items
            if key == "citations" { field.removeValue(forKey: "maxItems") }
            properties[key] = field
          }
        }
      }
      if name == "draft", var parts = properties["parts"] as? [String: Any],
        var item = parts["items"] as? [String: Any],
        var fields = item["properties"] as? [String: Any],
        var copy = fields["copy"] as? [String: Any]
      {
        copy.removeValue(forKey: "enum")
        fields["copy"] = copy
        item["properties"] = fields
        parts["items"] = item
        properties["parts"] = parts
      }
      parameters["properties"] = properties
      function["parameters"] = parameters
      tools[index]["function"] = function
    }
    return try tools.map {
      try $0.mapValues(sendable)
    }
  }

  /// Checks the complete schema after successful native completion. This does
  /// not replace workbook evidence, domain or action-permission checks.
  public func validate(_ call: SplashToolCandidate) throws {
    guard let schema = schemas[call.name], call.arguments.count <= 256 * 1024,
      let arguments = try JSONSerialization.jsonObject(with: call.arguments) as? [String: Any]
    else {
      throw SplashError("Tool candidate is unavailable or malformed")
    }
    var nodes = 0
    try Self.validate(arguments, schema: schema, depth: 0, nodes: &nodes)
  }

  static func validName(_ name: String) -> Bool {
    !name.isEmpty && name.utf8.count <= 256
      && name.utf8.allSatisfy {
        (65...90).contains($0) || (97...122).contains($0) || (48...57).contains($0)
          || [45, 46, 95].contains($0)
      }
  }
  private static func json(_ value: Any) throws -> Data {
    try JSONSerialization.data(
      withJSONObject: value, options: [.sortedKeys, .fragmentsAllowed, .withoutEscapingSlashes])
  }
  private static func quote(_ string: String) throws -> String {
    String(decoding: try json(string), as: UTF8.self)
  }

  /// LLGuidance fixes JSON property order to the schema's insertion order.
  /// Put identity/type fields before optional metadata so choosing `id` does
  /// not irreversibly exclude a later formula. The reference receives this same
  /// app-owned ordering; no grammar-library behavior is changed or weakened.
  /// The order of a tool's own parameters in the grammar: by name, as the template writes a
  /// call's arguments, each one optional unless required. Objects inside a parameter follow
  /// `propertyOrder` instead.
  package static func parameterOrder(_ schema: [String: Any]) -> [String] {
    ((schema["properties"] as? [String: Any]) ?? [:]).keys.sorted()
  }
  /// The order of an object schema's properties in the grammar.
  package static func propertyOrder(_ object: [String: Any]) -> [String] {
    guard let properties = object["properties"] as? [String: Any] else { return [] }
    let required = (object["required"] as? [String] ?? []).filter { properties[$0] != nil }
    // Select the component/bound behavior before its optional arguments.
    // Fixed property order must not hide placement after componentID, typed
    // arguments after choosing a definitionBinding, or a component's table
    // after its other fields. size comes right after the required fields:
    // real-model transcripts (November 26, 2026) show the model writes a
    // component as id, type, title, size and then stops, so with size last a
    // size written early closed every later field. Retried buttons lost their
    // definitionBinding and "make it a bar chart" replaces never carried
    // chartStyle. With size here, writing it early closes nothing.
    let early = ["size"].filter { properties[$0] != nil && !required.contains($0) }
    let selectors = ["componentID", "definitionBinding", "datasetID"].filter {
      properties[$0] != nil && !required.contains($0)
    }
    let first = required + early + selectors
    return first + properties.keys.filter { !first.contains($0) }.sorted()
  }
  /// A schema as the grammar compiler reads it, properties in the order the model writes them:
  /// by name for the arguments object and its root alternatives, `propertyOrder` below.
  private static func schemaJSON(_ value: Any, root: Bool = false) throws -> String {
    if let object = value as? [String: Any] {
      let fields = try object.keys.sorted().map { key -> String in
        let body: String
        if key == "properties", let properties = object[key] as? [String: Any] {
          let names = root ? parameterOrder(object) : propertyOrder(object)
          body =
            "{"
            + (try names.map { try quote($0) + ":" + schemaJSON(properties[$0]!) }).joined(
              separator: ",") + "}"
        } else if key == "anyOf", root, let alternatives = object[key] as? [Any] {
          body = "[" + (try alternatives.map { try schemaJSON($0, root: true) }).joined(separator: ",") + "]"
        } else {
          body = try schemaJSON(object[key]!)
        }
        return try quote(key) + ":" + body
      }
      return "{" + fields.joined(separator: ",") + "}"
    }
    if let array = value as? [Any] {
      return "[" + (try array.map { try schemaJSON($0) }).joined(separator: ",") + "]"
    }
    return String(decoding: try json(value), as: UTF8.self)
  }
  private static func typeNames(_ node: [String: Any]) -> Set<String>? {
    if let type = node["type"] as? String { return [type] }
    if let types = node["type"] as? [String] { return Set(types) }
    return nil
  }
  private static func normalize(_ schema: Any, depth: Int, nodes: inout Int) throws -> Any {
    nodes += 1
    guard depth <= 24, nodes <= 32768 else {
      throw SplashError("Workbook schema exceeds its structure limit")
    }
    if let value = schema as? NSNumber, CFGetTypeID(value) == CFBooleanGetTypeID() {
      return value.boolValue
    }
    guard var node = schema as? [String: Any] else {
      throw SplashError("Workbook schema is not an object")
    }
    let keywords: Set<String> = [
      "type", "description", "title", "properties", "required", "additionalProperties", "items",
      "minItems", "maxItems", "minLength", "maxLength", "minimum", "maximum", "exclusiveMinimum",
      "exclusiveMaximum", "enum", "const", "anyOf",
    ]
    guard Set(node.keys).isSubset(of: keywords) else {
      throw SplashError("Unsupported workbook schema keyword")
    }
    if let alternatives = node["anyOf"] {
      guard let alternatives = alternatives as? [Any], (1...16).contains(alternatives.count)
      else { throw SplashError("Malformed workbook schema alternatives") }
      node["anyOf"] = try alternatives.map {
        try normalize($0, depth: depth + 1, nodes: &nodes)
      }
    }
    if let names = typeNames(node) {
      guard !names.isEmpty, names.isSubset(of: types) else {
        throw SplashError("Unsupported workbook schema type")
      }
    } else if node["type"] != nil {
      throw SplashError("Malformed workbook schema type")
    }
    for key in ["description", "title"] where node[key] != nil {
      guard node[key] is String else { throw SplashError("Malformed schema annotation") }
    }
    if let properties = node["properties"] {
      guard let properties = properties as? [String: Any], properties.count <= 128 else {
        throw SplashError("Malformed schema properties")
      }
      node["properties"] = try properties.mapValues {
        try normalize($0, depth: depth + 1, nodes: &nodes)
      }
    }
    if let required = node["required"] {
      guard let required = required as? [String], Set(required).count == required.count,
        required.allSatisfy({ (node["properties"] as? [String: Any])?[$0] != nil })
      else { throw SplashError("Malformed required schema fields") }
    }
    if let additional = node["additionalProperties"] {
      node["additionalProperties"] = try normalize(additional, depth: depth + 1, nodes: &nodes)
    } else if typeNames(node)?.contains("object") == true || node["properties"] != nil {
      node["additionalProperties"] = true
    }
    if let items = node["items"] {
      node["items"] = try normalize(items, depth: depth + 1, nodes: &nodes)
    } else if typeNames(node)?.contains("array") == true {
      node["items"] = true
    }
    for key in [
      "minItems", "maxItems", "minLength", "maxLength", "minimum", "maximum", "exclusiveMinimum",
      "exclusiveMaximum",
    ] {
      if let value = node[key] {
        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
          number.doubleValue.isFinite
        else {
          throw SplashError("Malformed schema numeric bound")
        }
        if key.hasSuffix("Items") || key.hasSuffix("Length") {
          guard number.doubleValue >= 0, number.doubleValue <= 1_000_000,
            number.doubleValue.rounded() == number.doubleValue
          else {
            throw SplashError("Unsupported schema size bound")
          }
        }
      }
    }
    for (minimum, maximum) in [
      ("minItems", "maxItems"), ("minLength", "maxLength"), ("minimum", "maximum"),
    ] {
      if let a = node[minimum] as? NSNumber, let b = node[maximum] as? NSNumber,
        a.compare(b) == .orderedDescending
      {
        throw SplashError("Contradictory schema bounds")
      }
    }
    if let values = node["enum"] {
      guard let values = values as? [Any], !values.isEmpty, values.count <= 256 else {
        throw SplashError("Malformed schema enumeration")
      }
    }
    return node
  }

  private static func closed(_ schema: [String: Any]) -> Bool {
    (schema["additionalProperties"] as? NSNumber).map({
      CFGetTypeID($0) == CFBooleanGetTypeID() && !$0.boolValue
    }) == true
  }

  /// A root object may narrow its fields with alternative closed objects, such as a read whose
  /// ID choices depend on its kind. Each names only fields of the root, which keeps the union
  /// that output parsing and the prompt use, and the grammar emits exactly one alternative.
  private static func rootAlternatives(_ schema: [String: Any], within properties: [String: Any])
    -> Bool
  {
    guard let alternatives = schema["anyOf"] else { return true }
    guard let alternatives = alternatives as? [[String: Any]] else { return false }
    return alternatives.allSatisfy { alternative in
      guard alternative["type"] as? String == "object", closed(alternative),
        alternative["anyOf"] == nil,
        let fields = alternative["properties"] as? [String: Any]
      else { return false }
      let required = Set(alternative["required"] as? [String] ?? [])
      return Set(fields.keys).isSubset(of: Set(properties.keys))
        && required.isSubset(of: Set(fields.keys))
    }
  }

  /// A call's arguments: one JSON object of the tool's schema (Splash's `_json_arguments`), with
  /// the whitespace between its tokens bounded. Its own fields come in name order, as the
  /// template sorts them; objects inside follow `propertyOrder`.
  private static func arguments(_ schema: [String: Any]) throws -> String {
    var root = schema
    root["x-guidance"] = ["lenient": true, "whitespace_pattern": whitespace]
    return "%llguidance {}\nstart: %json " + (try schemaJSON(root, root: true)) + "\n"
  }

  private static func validate(_ value: Any, schema: Any, depth: Int, nodes: inout Int) throws {
    nodes += 1
    guard depth <= 32, nodes <= 65536 else {
      throw SplashError("Tool arguments exceed the structure limit")
    }
    if let allowed = schema as? NSNumber, CFGetTypeID(allowed) == CFBooleanGetTypeID() {
      guard allowed.boolValue else { throw SplashError("Tool argument is not allowed") }
      // Even an unconstrained field still obeys the data bounds below.
      try validate(value, schema: [String: Any](), depth: depth, nodes: &nodes)
      return
    }
    let schema = schema as! [String: Any]
    if let alternatives = schema["anyOf"] as? [Any] {
      var matched = false
      for alternative in alternatives {
        do {
          try validate(value, schema: alternative, depth: depth + 1, nodes: &nodes)
          matched = true
          break
        } catch {
          // Try the next branch within the same cumulative node budget.
        }
      }
      guard matched else { throw SplashError("Tool argument matches no schema alternative") }
    }
    let kind: String
    if value is String {
      kind = "string"
    } else if value is NSNull {
      kind = "null"
    } else if value is [String: Any] {
      kind = "object"
    } else if value is [Any] {
      kind = "array"
    } else if let number = value as? NSNumber {
      if CFGetTypeID(number) == CFBooleanGetTypeID() {
        kind = "boolean"
      } else {
        guard number.doubleValue.isFinite else { throw SplashError("Non-finite tool argument") }
        if !["f", "d"].contains(String(cString: number.objCType)),
          number.compare(NSNumber(value: Int64(9_007_199_254_740_991))) == .orderedDescending
            || number.compare(NSNumber(value: Int64(-9_007_199_254_740_991))) == .orderedAscending
        {
          throw SplashError("Tool integer exceeds the workbook's exact range; use a string")
        }
        kind = number.doubleValue.rounded() == number.doubleValue ? "integer" : "number"
      }
    } else {
      throw SplashError("Unsupported tool argument value")
    }
    if let expected = typeNames(schema),
      !expected.contains(kind) && !(kind == "integer" && expected.contains("number"))
    {
      throw SplashError("Tool argument has the wrong type")
    }
    if let constant = schema["const"], !equal(value, constant) {
      throw SplashError("Tool argument differs from its required value")
    }
    if let values = schema["enum"] as? [Any], !values.contains(where: { equal(value, $0) }) {
      throw SplashError("Tool argument is outside its enumeration")
    }
    if let object = value as? [String: Any] {
      let properties = schema["properties"] as? [String: Any] ?? [:]
      guard (schema["required"] as? [String] ?? []).allSatisfy({ object[$0] != nil }) else {
        throw SplashError("Required tool argument is missing")
      }
      for (key, child) in object {
        try validate(
          child, schema: properties[key] ?? schema["additionalProperties"] ?? true,
          depth: depth + 1, nodes: &nodes)
      }
    } else if let array = value as? [Any] {
      try checkSize(array.count, schema: schema, minimum: "minItems", maximum: "maxItems")
      for child in array {
        try validate(child, schema: schema["items"] ?? true, depth: depth + 1, nodes: &nodes)
      }
    } else if let string = value as? String {
      try checkSize(
        string.unicodeScalars.count, schema: schema, minimum: "minLength", maximum: "maxLength")
    } else if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
      for key in ["minimum", "maximum", "exclusiveMinimum", "exclusiveMaximum"] {
        if let bound = schema[key] as? NSNumber {
          let comparison = number.compare(bound)
          let failed =
            (key == "minimum" && comparison == .orderedAscending)
            || (key == "maximum" && comparison == .orderedDescending)
            || (key == "exclusiveMinimum" && comparison != .orderedDescending)
            || (key == "exclusiveMaximum" && comparison != .orderedAscending)
          if failed { throw SplashError("Tool number is outside its bounds") }
        }
      }
    }
  }
  private static func checkSize(
    _ count: Int, schema: [String: Any], minimum: String, maximum: String
  ) throws {
    if let bound = schema[minimum] as? NSNumber, count < bound.intValue {
      throw SplashError("Tool value is too short")
    }
    if let bound = schema[maximum] as? NSNumber, count > bound.intValue {
      throw SplashError("Tool value is too long")
    }
  }
  private static func equal(_ lhs: Any, _ rhs: Any) -> Bool {
    if let a = lhs as? NSNumber, let b = rhs as? NSNumber {
      return (CFGetTypeID(a) == CFBooleanGetTypeID()) == (CFGetTypeID(b) == CFBooleanGetTypeID())
        && a.compare(b) == .orderedSame
    }
    return (try? json(lhs)) == (try? json(rhs))
  }
}
