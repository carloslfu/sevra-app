import Foundation

public struct ComponentRow: Codable, Identifiable, Equatable, Sendable {
  public let id: String
  public let values: [String: Value]
}
public struct ComponentSnapshot: Codable, Sendable, Equatable {
  public let columns: [Column]
  public let rows: [ComponentRow]
  public let totalRows: Int
  public let captured: String

}
/// The visible first page and its coverage limits are frozen together. A pinned
/// search never reruns its query or resolves an old hit to the current item head.
public struct ComponentSearchSnapshot: Codable, Sendable, Equatable {
  public let query: String
  public let hits: [SearchHit]
  public let incomplete: Int
  public let hasMore: Bool
  public let revision: Int
  public let captured: String
}
extension Workbook {
  public func componentData(_ component: Component) throws -> ComponentSnapshot {
    if let snapshot = component.snapshot { return snapshot }
    if Self.showsQuery(component), let query = component.query {
      do { return try componentQuery(query).snapshot } catch let error as SevraError {
        // Saved views are checked when saved, so a query that fails now met a change since,
        // such as a renamed column or a removed table.
        // The person reads this on the view, so sql's advice to the model is left out.
        var reason = error.message
        for advice in [". Use the exact names", ". SELECT * FROM columns"] {
          if let range = reason.range(of: advice) { reason = String(reason[..<range.lowerBound]) + "." }
        }
        throw SevraError(
          "view_query",
          "This view's query no longer runs: " + reason + " Ask in chat to fix the view.")
      }
    }
    guard let id = component.datasetID else {
      throw SevraError("view", "This component has no table binding.")
    }
    return try synchronized {
      try db.readTransaction {
        let table = try dataset(id)
        // A removed table keeps its rows so it can be restored. A view must not go on
        // showing their totals as if the table were still there.
        try require(
          !table.archived, "view_table",
          "This shows the table \(table.title), which was removed. Restore the table, or ask in chat to change the view."
        )
        let values = try rows(id, limit: 1000).map {
          ComponentRow(id: $0.id, values: calculatedValues($0, columns: table.columns))
        }
        return ComponentSnapshot(
          columns: table.columns, rows: values, totalRows: table.rowCount, captured: timestamp())
      }
    }
  }
  public func componentMetric(_ component: Component, data: ComponentSnapshot) throws -> String {
    let function = component.aggregation ?? "SUM"
    // The column a number is of must still be there. A dropped column would read as blank
    // cells, and a total of blanks is 0.
    if let column = component.y {
      try require(
        data.columns.contains { $0.id == column }, "view_column",
        "This shows the column \(column), which is no longer in its table. Ask in chat to change the view."
      )
    }
    // A count is of rows, and the table knows how many it has however many are loaded.
    if function == "COUNT" { return String(data.totalRows) }
    try require(
      data.rows.count == data.totalRows, "view_limit",
      component.query != nil
        ? "This metric's query returns more than 1,000 rows. Add them up in the query instead, such as SELECT sum(amount) AS total; a partial sum would be misleading."
        : "This metric exceeds 1,000 rows. Show it with a query that adds them up, such as SELECT sum(amount) AS total; a partial sum would be misleading."
    )
    guard let column = component.y else {
      throw SevraError("view", "A metric needs a value column.")
    }
    // A blank cell is not a number yet, as in a spreadsheet. Text that is not a number is an
    // error, so a typo is not silently left out of a total.
    let numbers = try data.rows.compactMap { row -> Decimal? in
      let text = row.values[column]?.text ?? ""
      return text.trimmingCharacters(in: .whitespaces).isEmpty ? nil : try Numbers.decimal(text)
    }
    guard var result = numbers.first else {
      // A total of nothing is 0. An average, a minimum or a maximum of nothing does not exist.
      return function == "SUM" ? "0" : "No values yet"
    }
    for number in numbers.dropFirst() {
      switch function {
      case "MIN": result = min(result, number)
      case "MAX": result = max(result, number)
      case "SUM", "AVERAGE": result = try Numbers.binary(result, number, op: "+")
      default: throw SevraError("view", "Unsupported metric aggregation.")
      }
    }
    if function == "AVERAGE" {
      result = try Numbers.binary(result, Decimal(numbers.count), op: "/")
      // An average is shown, not stored: six places, not the 38 digits a division can run to.
      var exact = result
      NSDecimalRound(&result, &exact, 6, .plain)
    }
    return Numbers.string(result)
  }
  /// Pin values, exact item versions and bounded search results in one transaction.
  @discardableResult public func pinSpace(
    _ id: String, title: String? = nil, token: String = identifier(),
    cancellation: Cancellation = .init()
  ) throws -> String {
    try cancellation.check()
    let result = try mutation(
      "pin_space", token: token,
      request: .object(["id": .string(id), "title": title.map(Value.string) ?? .null])
    ) {
      guard let space = try spaces().first(where: { $0.id == id }) else {
        throw SevraError("view", "Space not found.")
      }
      if let title {
        try require(
          !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.utf8.count <= 500,
          "view", "Use a space title of up to 500 bytes.")
      }
      let captured = space.definition.pinnedAt ?? timestamp()
      let revision = try revision()
      func pin(_ component: Component) throws -> Component {
        try cancellation.check()
        try require(
          !SpaceDefinition.sectionTypes.contains(component.type)
            && !["form", "app", "button"].contains(component.type),
          "view_limit",
          "Live workbook sections, forms and buttons cannot be frozen. Snapshot a space containing bound business views."
        )
        var copy = component
        if ["calculation", "query"].contains(component.type), component.evaluationSnapshot == nil {
          let evaluation = try componentDefinitionResult(component, cancellation: cancellation)
          copy.definitionBinding = .object([
            "mode": .string("exact"), "versionID": evaluation["definitionID"],
          ])
          copy.evaluationSnapshot = .init(
            evaluation: evaluation, captured: captured,
            inputPopulation: component.type == "query"
              ? try definitionQueryPopulation(evaluation, cancellation: cancellation) : nil)
          try validateDefinitionComponent(copy, pinned: true)
        }
        if component.datasetID != nil || Self.showsQuery(component) {
          let snapshot = try componentData(component)
          try require(
            snapshot.totalRows == snapshot.rows.count, "view_limit",
            "Pinning currently supports complete tables of up to 1,000 rows.")
          copy.snapshot = snapshot
        }
        if ["document", "asset"].contains(component.type), let id = component.itemID {
          copy.itemID = try item(id).id
        }
        if component.type == "search", component.searchSnapshot == nil {
          let query = component.query ?? ""
          let page = try search(query, limit: 8, cancellation: cancellation)
          copy.searchSnapshot = ComponentSearchSnapshot(
            query: query, hits: page.hits, incomplete: page.incomplete,
            hasMore: page.nextCursor != nil, revision: revision, captured: captured)
        }
        copy.children = try component.children?.map(pin)
        try cancellation.check()
        return copy
      }
      let definition = SpaceDefinition(
        components: try space.definition.components.map(pin), pinnedAt: captured)
      let data = try encoded(definition).json()
      try cancellation.check()
      let saved = identifier()
      let date = timestamp()
      var base = space.title
      let suffix = " · " + timestamp()
      while base.utf8.count + suffix.utf8.count > 500 { base.removeLast() }
      let name = title ?? base + suffix
      let values: [Value] = [
        .string(saved), .string(name), .string(data), .number(1), .string(date),
      ]
      try db.execute("INSERT INTO spaces VALUES(?,?,?,?,?)", values)
      try db.execute(
        "INSERT INTO space_versions VALUES(?,?,?,?,?)",
        [.string(saved), .number(1), .string(name), .string(data), .string(date)])
      return .string(saved)
    }
    return result.text
  }
  public func columnHistory(_ id: String) throws -> [Value] {
    try datasetDefinitions(id).map { try encoded($0) }
  }
  public func restoreColumns(_ id: String, version: Int) throws {
    let saved = try synchronized {
      try db.scalar(
        "SELECT id FROM column_versions WHERE dataset_id=? AND version=?",
        [.string(id), .number(Double(version))]
      ).text
    }
    let base = try datasetDefinition(id)
    _ = try restoreDatasetDefinition(
      id, definitionID: saved, expectedVersion: base.version,
      expectedDefinitionID: base.id)
  }
}
