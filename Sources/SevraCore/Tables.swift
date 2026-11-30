import Foundation

public struct Column: Codable, Identifiable, Equatable, Sendable {
  public var id: String
  public var title: String
  public var type: String
  public var formula: String?
  public var unit: String?
  public var required: Bool?
  public var unique: Bool?
  /// What a new row holds in this column when whoever adds it leaves the column out.
  public var defaultValue: ColumnDefault?
  /// A new row that leaves this column out gets the largest whole number in it plus one, as
  /// SQLite numbers an INTEGER PRIMARY KEY. Every row holds a distinct whole number here.
  public var autoNumber: Bool?
  /// Sets of other columns that, with this one, no two rows share all the values of, as
  /// SQLite's UNIQUE(habit, day) keeps them: each set lists the other columns' ids and is kept
  /// on the set's first column. A row with an empty value in the set is not compared, as in
  /// SQLite.
  public var uniqueWith: [[String]]?
  public init(
    id: String, title: String, type: String = "text", formula: String? = nil, unit: String? = nil,
    required: Bool? = nil, unique: Bool? = nil, defaultValue: ColumnDefault? = nil,
    autoNumber: Bool? = nil, uniqueWith: [[String]]? = nil
  ) {
    self.uniqueWith = uniqueWith
    self.id = id
    self.title = title
    self.type = type
    self.formula = formula
    self.unit = unit
    self.required = required
    self.unique = unique
    self.defaultValue = defaultValue
    self.autoNumber = autoNumber
  }
  /// No two rows share a value: a unique column, or one that numbers its rows.
  public var distinct: Bool { unique == true || autoNumber == true }
}
extension [Column] {
  /// Every set of columns no two rows share, by column id, each led by the column that keeps it.
  public var uniqueSets: [[String]] {
    flatMap { column in (column.uniqueWith ?? []).map { [column.id] + $0 } }
  }
}
/// A column's default: a fixed value, or the Mac's local date or time when the row is added.
public struct ColumnDefault: Codable, Equatable, Sendable {
  public var value: String?
  /// `date`, `datetime` or `time`.
  public var now: String?
  public init(value: String) { self.value = value }
  public init(now: String) { self.now = now }
  public static let clocks = ["date", "datetime", "time"]
  /// The value a row added at `date` gets, in the Mac's time zone. A text column holds what
  /// SQLite's date functions write; a date column holds a date or a timestamp with its offset.
  public func text(at date: Date, type: String, timeZone: TimeZone = .current) -> String {
    guard let now else { return value ?? "" }
    let format = DateFormatter()
    format.calendar = Calendar(identifier: .gregorian)
    format.locale = Locale(identifier: "en_US_POSIX")
    format.timeZone = timeZone
    switch (now, type) {
    case ("date", _): format.dateFormat = "yyyy-MM-dd"
    case ("time", _): format.dateFormat = "HH:mm:ss"
    case (_, "date"): format.dateFormat = "yyyy-MM-dd'T'HH:mm:ssxxxxx"
    default: format.dateFormat = "yyyy-MM-dd HH:mm:ss"
    }
    return format.string(from: date)
  }
  /// The default as SQL writes it for a column of `type`.
  public func sql(_ type: String = "text") -> String {
    if type == "decimal", let value { return value }
    switch now {
    case "date"?: return "CURRENT_DATE"
    case "datetime"?: return "CURRENT_TIMESTAMP"
    case "time"?: return "CURRENT_TIME"
    default: return "'" + (value ?? "").replacingOccurrences(of: "'", with: "''") + "'"
    }
  }
}
public struct Dataset: Codable, Identifiable, Sendable {
  public let id: String
  public let title: String
  public let columns: [Column]
  public let rowCount: Int
  public let version: Int
  public let definitionID: String
  public let archived: Bool
  /// Rows in the source while an import is unfinished, so a partial table never reads as whole.
  public let unfinishedImportTotal: Int?
}
public struct RowEdit: Codable, Sendable {
  public let id: String
  public let values: [String: Value]
  public init(id: String, values: [String: Value]) {
    self.id = id
    self.values = values
  }
}
public struct TableEdit: Codable, Sendable {
  public let id: String
  public let items: [Item]
}
/// The grid's rows, totals, schema and calculated values belong to one read snapshot.
public struct TablePage: Sendable {
  public let dataset: Dataset
  public let rows: [Item]
  public let values: [[String: Value]]
  public let total: Int
  public let revision: Int
  public let offset: Int
  /// Excel formula cells on this page, by logical row and column.
  public let formulas: [String: [String: SheetFormulaCell]]
  public let formulaReport: SheetFormulaReport?
}
public enum CSV {
  /// Where the comma is the decimal mark, spreadsheets separate cells with semicolons. A first
  /// line with semicolons and no comma outside quotes is one of those files.
  public static func delimiter(of text: String) -> Character {
    var quoted = false
    var semicolon = false
    var tab = false
    for scalar in text.unicodeScalars {
      if scalar == "\"" { quoted.toggle() }
      if quoted { continue }
      if scalar == "," { return "," }
      if scalar == ";" { semicolon = true }
      if scalar == "\t" { tab = true }
      if scalar == "\n" || scalar == "\r" { break }
    }
    // A file of tab-separated values is often saved with a .csv name.
    return semicolon ? ";" : tab ? "\t" : ","
  }
  public static func parse(
    _ text: String, delimiter: Character = ",", cancellation: Cancellation = .init()
  ) throws -> [[String]] {
    try cancellation.check()
    try require(text.utf8.count <= 32_000_000, "csv_limit", "CSV exceeds the 32 MB text limit.")
    var result: [[String]] = []
    var row: [String] = []
    var field = ""
    var quoted = false
    var started = false
    // Separators are single scalars, so a combining mark after one must not hide it.
    let scalars = text.unicodeScalars
    let separator = delimiter.unicodeScalars.first!
    // Tab-separated text comes from other programs, which quote a cell only when it holds a tab,
    // line break or quote. Any other quote is part of the cell, as in 5" pipe.
    let literalQuotes = separator == "\t"
    var i =
      scalars.first == "\u{feff}" ? scalars.index(after: scalars.startIndex) : scalars.startIndex
    var fieldBytes = 0
    var processed = 0
    var cells = 0
    var blankLines = 0
    func appendRow() throws {
      try require(
        row.count <= 500 && result.count < 100_000, "csv_limit",
        "CSV exceeds the column or row limit.")
      cells += row.count
      try require(cells <= 1_000_000, "csv_limit", "CSV exceeds one million cells.")
      result.append(row)
    }
    func closes(after start: String.UnicodeScalarView.Index) -> Bool {
      var at = start
      while at < scalars.endIndex {
        let next = scalars.index(after: at)
        guard scalars[at] == "\"" else {
          at = next
          continue
        }
        guard next < scalars.endIndex else { return true }
        guard scalars[next] == "\"" else {
          return [separator, "\n", "\r"].contains(scalars[next])
        }
        at = scalars.index(after: next)
      }
      return false
    }
    while i < scalars.endIndex {
      if processed % 4096 == 0 { try cancellation.check() }
      processed += 1
      let c = scalars[i]
      var next = scalars.index(after: i)
      if c == "\"" {
        started = true
        if quoted && next < scalars.endIndex && scalars[next] == "\"" {
          field.append("\"")
          fieldBytes += 1
          next = scalars.index(after: next)
        } else if quoted || (field.isEmpty && (!literalQuotes || closes(after: next))) {
          quoted.toggle()
        } else {
          // A quote inside an unquoted cell is part of the cell, as in 5" pipe. Spreadsheet
          // programs read it so, and refusing the whole file over it helps no one.
          field.append("\"")
          fieldBytes += 1
        }
      } else if c == separator && !quoted {
        started = true
        row.append(field)
        field = ""
        fieldBytes = 0
      } else if (c == "\n" || c == "\r") && !quoted {
        if c == "\r", next < scalars.endIndex, scalars[next] == "\n" {
          next = scalars.index(after: next)
        }
        if !started, (result.first?.count ?? 0) > 1 {
          // A blank line in a file of several columns separates rows. It is not a row of
          // empty cells.
        } else {
          blankLines = started ? 0 : blankLines + 1
          row.append(field)
          try appendRow()
        }
        started = false
        row = []
        field = ""
        fieldBytes = 0
      } else {
        started = true
        field.unicodeScalars.append(c)
        fieldBytes += UTF8.width(c)
      }
      try require(
        fieldBytes <= 1_000_000 && row.count < 500 && result.count <= 100_000, "csv_limit",
        "CSV exceeds the current field, column or row limit.")
      i = next
    }
    try cancellation.check()
    try require(!quoted, "csv", "Unclosed quoted CSV field.")
    if started || !field.isEmpty || !row.isEmpty {
      row.append(field)
      try appendRow()
      blankLines = 0
    }
    // Blank lines at the end of a file are not rows. A quoted empty cell is.
    result.removeLast(blankLines)
    return result
  }
  public static func encode(_ rows: [[String]]) -> String {
    rows.map { row in
      row.map { "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\"" }.joined(
        separator: ",")
    }.joined(separator: "\r\n") + "\r\n"
  }
}
extension Workbook {
  /// Columns named by a header row, as a delimited file's first row names them: each heading
  /// its title, a short unique ID from it, and decimal when every value under it is a number.
  static func headedColumns(_ header: [String], rows: ArraySlice<[String]>) -> [Column] {
    var used = Set<String>()
    return header.enumerated().map { i, name -> Column in
      let title =
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Column \(i+1)" : name
      // A heading is free text. Its ID only has to stay short, usable and unique.
      var id = String(
        title.lowercased().replacingOccurrences(
          of: "[^a-z0-9_]+", with: "_", options: .regularExpression
        ).prefix(90))
      if id.isEmpty || id.hasPrefix("_sevra_") { id = "column_\(i+1)" + id }
      while used.contains(id) { id += "_\(i+1)" }
      used.insert(id)
      return Column(
        id: id, title: title, type: numericColumn(rows, at: i) ? "decimal" : "text")
    }
  }
  /// Whether every nonempty value at a position is a number. 0012 and 12 are different codes:
  /// as decimals they would compare, group and sort as one. A run of 16 or more digits is an
  /// identifier such as a card or tracking number: a decimal column reads back only 15 digits
  /// in sql, where two of them would then match as one.
  static func numericColumn(_ rows: ArraySlice<[String]>, at i: Int) -> Bool {
    let samples = rows.compactMap { i < $0.count ? $0[i] : nil }.filter { !$0.isEmpty }
    return !samples.isEmpty && samples.allSatisfy(plainNumber)
  }
  private static func plainNumber(_ text: String) -> Bool {
    (try? Numbers.decimal(text)) != nil
      && text.range(of: "^[+-]?0[0-9]", options: .regularExpression) == nil
      && text.range(of: "^[+-]?[0-9]{16,}\\z", options: .regularExpression) == nil
  }
  /// How a delimited file writes the numbers of one column, when every nonempty value under
  /// the heading is a number written the same way: 1,250.00, $980.50, (120.00) or 1.234,56.
  /// Nil when the column is text or already plain. A file's own grouping and currency marks
  /// would otherwise leave the column as text, where a total adds only the leading digits.
  static func writtenNumbers(_ rows: ArraySlice<[String]>, at i: Int) -> ((String) -> String)? {
    let samples = rows.compactMap { i < $0.count ? $0[i] : nil }.filter { !$0.isEmpty }
    // Values that are all plain already are a decimal column, or codes that stay text.
    guard !samples.isEmpty, !samples.allSatisfy({ (try? Numbers.decimal($0)) != nil }) else {
      return nil
    }
    // One mark, a sign or accounting parentheses, around digits with grouping.
    func bare(_ text: String) -> (negative: Bool, digits: String)? {
      var value = text.trimmingCharacters(in: .whitespaces)
      var negative = false
      if value.hasPrefix("("), value.hasSuffix(")") {
        negative = true
        value = String(value.dropFirst().dropLast())
      }
      if value.hasPrefix("-") || value.hasPrefix("+") {
        guard !negative else { return nil }
        negative = value.hasPrefix("-")
        value.removeFirst()
      }
      for mark in ["$", "€", "£"] {
        if value.hasPrefix(mark) {
          value.removeFirst()
          break
        }
        if value.hasSuffix(mark) {
          value.removeLast()
          break
        }
      }
      value = value.trimmingCharacters(in: .whitespaces)
      if value.hasPrefix("-"), !negative {
        negative = true
        value.removeFirst()
      }
      return value.isEmpty ? nil : (negative, value)
    }
    func matches(_ text: String, _ pattern: String) -> Bool {
      text.range(of: "^(?:" + pattern + ")\\z", options: .regularExpression) != nil
    }
    let period = "[0-9]+(?:\\.[0-9]+)?|[0-9]{1,3}(?:,[0-9]{3})+(?:\\.[0-9]+)?"
    let comma = "[0-9]+(?:,[0-9]+)?|[0-9]{1,3}(?:\\.[0-9]{3})+(?:,[0-9]+)?"
    let parts = samples.map(bare)
    guard parts.allSatisfy({ $0 != nil }) else { return nil }
    let digits = parts.map { $0!.digits }
    // A leading zero before another digit is a code, as in a plain column.
    guard digits.allSatisfy({ !matches($0, "0[0-9].*|[0-9]{16,}") }) else { return nil }
    let decimalComma: Bool
    if digits.allSatisfy({ matches($0, period) }) {
      decimalComma = false
    } else if digits.allSatisfy({ matches($0, comma) }) {
      decimalComma = true
    } else {
      return nil
    }
    return { text in
      guard !text.isEmpty, let (negative, written) = bare(text) else { return text }
      let plain =
        decimalComma
        ? written.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        : written.replacingOccurrences(of: ",", with: "")
      return (negative ? "-" : "") + plain
    }
  }
  @discardableResult public func importCSV(
    _ sourceID: String, cancellation: Cancellation = .init(), worker: ExtractionWorker = .init(),
    progress: (Int, Int) -> Void = { _, _ in }
  ) throws -> Dataset {
    try trackStructuredIntake(sourceID, cancellation: cancellation) {
      try importCSVRows(sourceID, cancellation: cancellation, worker: worker, progress: progress)
    }
  }
  private func importCSVRows(
    _ sourceID: String, cancellation: Cancellation, worker: ExtractionWorker,
    progress: (Int, Int) -> Void
  ) throws -> Dataset {
    try cancellation.check()
    let source = try item(sourceID)
    guard let asset = source.assetID else { throw SevraError("csv", "CSV source has no file.") }
    let file = try assetURL(asset, verify: true, cancellation: cancellation)
    let format: StructuredFormat = file.pathExtension.lowercased() == "tsv" ? .tsv : .csv
    let rows = try worker.readTable(file, format: format, cancellation: cancellation)
      .sheets.first!.rows
    _ = try assetURL(asset, verify: true, cancellation: cancellation)
    guard let header = rows.first, !header.isEmpty else {
      throw SevraError("csv", "This CSV is empty.")
    }
    try require(
      rows.dropFirst().allSatisfy { $0.count <= header.count }, "csv_columns",
      "A data row has more values than the header. Correct the original header before importing.")
    try cancellation.check()
    var columns = Self.headedColumns(header, rows: rows.dropFirst())
    // A column of numbers the file wrote with grouping, a currency mark or a decimal comma
    // is a decimal column holding the plain numbers. The original keeps the file's own text.
    let written = columns.indices.map { Self.writtenNumbers(rows.dropFirst(), at: $0) }
    for (i, plain) in written.enumerated() where plain != nil { columns[i].type = "decimal" }
    return try importDataset(
      title: source.title, columns: columns,
      rows: rows.dropFirst().map { values in
        Dictionary(
          uniqueKeysWithValues: columns.enumerated().map { i, c in
            guard i < values.count, !values[i].isEmpty else { return (c.id, Value.null) }
            return (c.id, .string(written[i]?(values[i]) ?? values[i]))
          })
      }, sourceID: sourceID, cancellation: cancellation, progress: progress)
  }
  public func createDataset(
    title: String, columns: [Column], rows: [[String: Value]], sourceID: String,
    token: String = identifier()
  ) throws -> Dataset {
    _ = try item(sourceID)
    try require(
      !columns.isEmpty && columns.count <= 500 && Set(columns.map(\.id)).count == columns.count,
      "columns", "Columns require unique identifiers.")
    let id = identifier()
    let columnsJSON = try encoded(columns).json()
    return try mutation(
      "dataset", token: token,
      request: .object([
        "title": .string(title), "source": .string(sourceID), "columns": .string(columnsJSON),
        "rows": .string(try Self.rowDigest(rows)),
      ]),
      reading: { try dataset($0.text) },
      {
        try insertDataset(
          id: id, title: title, columns: columns, rows: rows, sourceID: sourceID,
          inputs: [sourceID],
          meaning: "actual")
        return .string(id)
      })
  }
  func insertDataset(
    id: String, title: String, columns: [Column], rows: [[String: Value]], sourceID: String,
    inputs: [String], meaning: String
  ) throws {
    try require(
      !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.utf8.count <= 4096,
      "title", "Use a nonempty table title of up to 4,096 bytes.")
    let columnsJSON = try encoded(columns).json()
    try validateColumns(columns)
    try validateDecisionActor(db.changes?.actor ?? .programmatic("SevraCore.createDataset"))
    let definitionSource = try insertItem(
      category: "source", kind: "decision",
      title: "Create table definition: " + String(title.prefix(500)),
      text: (db.changes?.actor.label ?? "The calling program") + " created this table definition.",
      data: try decisionData(
        nil, additional: ["datasetID": .string(id), "columns": try encoded(columns)]),
      meaning: "actual", status: "accepted", scenario: "actual",
      inputs: [sourceID] + decisionInputs(),
      transformation: "decision-dataset-definition-v1")
    let definitionID = identifier()
    try db.execute(
      "INSERT INTO datasets VALUES(?,?,?,?,?,?,?,?)",
      [
        .string(id), .string(title), .string(columnsJSON), .string(sourceID),
        .string(ManagedDatasetSchema(datasetID: id, version: 1, columns: columns).table),
        .number(1), .bool(false), .string(definitionID),
      ])
    try db.materializeManagedSchema(
      before: nil,
      after: .init(datasetID: id, version: 1, columns: columns))
    try db.execute(
      "INSERT INTO column_versions VALUES(?,?,?,?,?,?,?,?,?)",
      [
        .string(definitionID), .string(id), .number(1), .null, .string(title), .string(columnsJSON),
        .bool(false), .string(definitionSource), .string(timestamp()),
      ])
    for (n, values) in rows.enumerated() {
      try validateValues(values, columns: columns)
      let itemID = try insertItem(
        category: "record", kind: "row", title: "\(title.prefix(500)), row \(n+1)",
        text: values.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value.text)" }.joined(
          separator: "\n"), data: .object(values), meaning: meaning, status: "accepted",
        scenario: meaning == "actual" ? "actual" : "planning", inputs: inputs,
        transformation: "table-intake-v1", controlInputs: [definitionSource])
      let row = try item(itemID)
      try insertDatasetMember(id, ordinal: n, logicalID: row.logicalID)
    }
  }
  public func dataset(_ id: String) throws -> Dataset {
    try synchronized {
      try db.readTransaction {
        guard
          let d = try db.execute(
            "SELECT * FROM datasets WHERE id=?",
            [.string(id)]
          ).first
        else { throw SevraError("not_found", "Table not found.") }
        let schema = try ManagedDatasetSchema.decode(d)
        let count =
          try db.scalar("SELECT count(*) FROM " + ChangeFormat.quote(schema.table)).int ?? 0
        let intake = try db.execute(
          "SELECT value FROM meta WHERE key=?", [.string("intake:" + id)]
        ).first.map { try Value.parse($0["value"]!.text) }
        return Dataset(
          id: id, title: d["title"]!.text,
          columns: try JSONDecoder().decode([Column].self, from: Data(d["columns"]!.text.utf8)),
          rowCount: count, version: schema.version, definitionID: d["definition_id"]!.text,
          archived: d["archived"]?.int == 1,
          unfinishedImportTotal: intake?["state"].text == "partial" ? intake?["total"].int : nil)
      }
    }
  }
  /// The Source a table was made from, which stands for the table in a citation.
  public func datasetSource(_ id: String) throws -> String? {
    try synchronized {
      try db.scalar("SELECT source_id FROM datasets WHERE id=?", [.string(id)]).string
    }
  }
  public func datasets(archived: Bool = false) throws -> [Dataset] {
    try synchronized {
      try db.readTransaction {
        try db.execute(
          "SELECT id FROM datasets WHERE archived=? ORDER BY title,rowid LIMIT 500", [.bool(archived)]
        ).map {
          try dataset($0["id"]!.text)
        }
      }
    }
  }
  public func rows(
    _ datasetID: String, offset: Int = 0, limit: Int = 200, query: String = "", sort: String? = nil,
    descending: Bool = false, omittingRow: String? = nil
  ) throws -> [Item] {
    try synchronized {
      try db.readTransaction {
        let schema = try db.managedSchema(datasetID)
        var (filter, args) = try rowPredicate(query, schema: schema, omittingRow: omittingRow)
        var order = "n.\"_sevra_ordinal\",n.\"_sevra_row\""
        if let sort {
          guard let column = schema.columns.first(where: { $0.id == sort }) else {
            throw SevraError("column", "Unknown sort column.")
          }
          try require(
            column.formula == nil, "sort_formula",
            "Sort a stored column; calculated-column sorting needs a materialized result.")
          order =
            "n." + ChangeFormat.quote(schema.field(column.id))
            + (column.type == "text" ? " COLLATE NOCASE" : "")
            + (descending ? " DESC" : " ASC") + "," + order
        }
        args += [.number(Double(min(max(limit, 1), 1000))), .number(Double(max(offset, 0)))]
        let metadata = [
          "id", "logical_id", "version", "category", "kind", "title", "meaning",
          "status", "scenario", "body", "asset_id", "supersedes", "created",
        ].map { "i." + $0 }
        return try db.execute(
          "SELECT " + (metadata + ["n.*"]).joined(separator: ",")
            + " FROM " + ChangeFormat.quote(schema.table)
            + " n JOIN items i ON i.id=n.\"_sevra_item\"" + filter + " ORDER BY " + order
            + " LIMIT ? OFFSET ?", args
        ).map { raw in
          var row = raw
          row["data"] = .string(try Value.object(schema.values(raw)).json())
          return try decodeItem(row)
        }
      }
    }
  }
  public func filteredRowCount(
    _ datasetID: String, query: String, omittingRow: String? = nil
  ) throws -> Int {
    try synchronized {
      let schema = try db.managedSchema(datasetID)
      let (filter, args) = try rowPredicate(query, schema: schema, omittingRow: omittingRow)
      if filter.isEmpty { return try dataset(datasetID).rowCount }
      return try db.scalar(
        "SELECT count(*) FROM " + ChangeFormat.quote(schema.table) + filter, args
      ).int ?? 0
    }
  }
  private func rowPredicate(_ query: String, schema: ManagedDatasetSchema, omittingRow: String?)
    throws -> (String, [Value])
  {
    let (filter, filterArguments) = try rowFilter(query, schema: schema)
    var predicates: [String] = []
    var arguments = filterArguments
    if !filter.isEmpty { predicates.append("\"_sevra_item\" IN " + filter) }
    if let omittingRow {
      predicates.append("\"_sevra_logical\" <> ?")
      arguments.append(.string(omittingRow))
    }
    return (predicates.isEmpty ? "" : " WHERE " + predicates.joined(separator: " AND "), arguments)
  }
  /// The search index also holds each row's title and column IDs, which every row shares. It
  /// finds the candidates, and the row's own cells decide.
  private func rowFilter(_ query: String, schema: ManagedDatasetSchema) throws -> (String, [Value])
  {
    if rememberedFilter == query + "\u{1f}" + schema.table {
      return ("(SELECT item FROM temp.filtered_rows)", [])
    }
    let term = try searchTerms(query, in: "search_fts")
    if term.isEmpty { return ("", []) }
    return (
      "(SELECT c.item_id FROM search_fts JOIN chunks c ON c.id=search_fts.rowid JOIN items f ON f.id=c.item_id WHERE search_fts MATCH ? AND SEVRA_ROW_HOLDS(f.data,?,?))",
      [
        .string(term), .string(query),
        .string(schema.columns.map(\.id).joined(separator: "\u{1f}")),
      ]
    )
  }
  /// The same words the index reads: runs of letters and digits, without case or accents.
  private static func filterWords(_ text: String) -> [String] {
    text.components(separatedBy: CharacterSet.alphanumerics.inverted)
      .filter { word in
        word.unicodeScalars.contains { !CharacterSet.nonBaseCharacters.contains($0) }
      }
      .map { $0.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
  }
  static func rowHolds(_ data: String, query: String, columns: String) -> Bool {
    guard let row = try? Value.parse(data) else { return false }
    let active = Set(columns.components(separatedBy: "\u{1f}"))
    let words = row.object.filter { active.contains($0.key) }.values.flatMap {
      filterWords($0.text)
    }
    return filterWords(query).prefix(24).allSatisfy { term in
      words.contains { isUnspaced(term) ? $0.contains(term) : $0.hasPrefix(term) }
    }
  }
  public func tablePage(
    _ datasetID: String, offset: Int = 0, limit: Int = 200, query: String = "",
    sort: String? = nil, descending: Bool = false, omittingRow: String? = nil
  ) throws -> TablePage {
    try synchronized {
      try db.readTransaction {
        let table = try dataset(datasetID)
        // A filter can read every row's cells, about 1 s per 100,000, so a page and its count
        // share one reading.
        let schema = try db.managedSchema(datasetID)
        let (filter, arguments) = try rowFilter(query, schema: schema)
        if !filter.isEmpty {
          try db.execute("CREATE TEMP TABLE IF NOT EXISTS filtered_rows(item TEXT PRIMARY KEY)")
          try db.execute("DELETE FROM temp.filtered_rows")
          try db.execute(
            "INSERT OR IGNORE INTO temp.filtered_rows SELECT * FROM " + filter, arguments)
          rememberedFilter = query + "\u{1f}" + schema.table
        }
        defer { rememberedFilter = nil }
        let rows = try rows(
          datasetID, offset: offset, limit: limit, query: query, sort: sort,
          descending: descending, omittingRow: omittingRow)
        let formulas = try sheetFormulaPage(datasetID, rows: rows)
        return TablePage(
          dataset: table, rows: rows,
          values: rows.map { calculatedValues($0, columns: table.columns) },
          total: try filteredRowCount(datasetID, query: query, omittingRow: omittingRow),
          revision: try revision(),
          offset: max(0, offset), formulas: formulas?.cells ?? [:], formulaReport: formulas?.report)
      }
    }
  }
  public func calculatedValues(_ row: Item, columns: [Column]) -> [String: Value] {
    let active = Self.activeValues(row.data.object, columns: columns)
    var output = active
    var visiting = Set<String>()
    var cache: [String: Decimal] = [:]
    let raw = active.filter { entry in
      !columns.contains { $0.id == entry.key && $0.formula != nil }
    }
    var datasetID: String?
    func resolve(_ column: Column) throws -> Decimal {
      if let found = cache[column.id] { return found }
      try require(
        !visiting.contains(column.id), "formula_cycle", "Formula cycle at \(column.title).")
      try require(visiting.count < 128, "formula_limit", "Column dependency depth exceeds 128.")
      visiting.insert(column.id)
      defer { visiting.remove(column.id) }
      guard let formula = column.formula else {
        return try Numbers.decimal(raw[column.id]?.text ?? "")
      }
      let result = try Numbers.calculate(
        formula, values: raw, units: { Self.unit(of: $0, columns: columns) },
        resolve: { name in
          if let c = columns.first(where: { $0.id == name }) { return try resolve(c) }
          if datasetID == nil {
            datasetID = try self.synchronized {
              try self.db.scalar(
                "SELECT dataset_id FROM dataset_rows WHERE logical_id=?", [.string(row.logicalID)]
              ).string
            }
          }
          guard let id = datasetID else {
            throw SevraError("cell", "This row has no table for cell references.")
          }
          return try Numbers.decimal(self.cellValue(id, address: name))
        })
      let decimal = try Numbers.decimal(result)
      cache[column.id] = decimal
      return decimal
    }
    for c in columns where c.formula != nil {
      do { output[c.id] = .string(try Numbers.string(resolve(c))) } catch {
        output[c.id] = .string("#ERROR: " + error.localizedDescription)
      }
    }
    return output
  }
  /// The unit of a column named in a formula, by its ID or a cell address in it.
  private static func unit(of name: String, columns: [Column]) -> String? {
    if let column = columns.first(where: { $0.id == name }) { return column.unit }
    guard let (index, _) = try? CellReference.parse(name), columns.indices.contains(index) else {
      return nil
    }
    return columns[index].unit
  }
  static func whole(_ number: Decimal) -> Bool {
    var input = number
    var output = Decimal()
    NSDecimalRound(&output, &input, 0, .down)
    return output == number
  }
  public func validateColumns(_ columns: [Column]) throws {
    try ManagedDatasetSchema.validateColumns(columns)
  }
  public func validateValues(_ values: [String: Value], columns: [Column]) throws {
    try require(
      Set(values.keys).isSubset(of: Set(columns.map(\.id))), "column",
      "A row contains an unknown column.")
    for c in columns where c.formula == nil {
      let v = values[c.id] ?? .null
      try require(
        (c.required != true && c.autoNumber != true) || (v != .null && !v.text.isEmpty),
        "required", c.title + " requires a value.")
      if v == .null || v.text.isEmpty { continue }
      if c.autoNumber == true {
        try require(
          Self.whole(try Numbers.decimal(v.text)), "column_number",
          c.title + " numbers the rows, so it holds whole numbers, and " + v.text + " is not one.")
        // sql reads a number as 15 digits, so a longer one could not be read back or changed.
        try require(
          abs(try Numbers.decimal(v.text)) < 1_000_000_000_000_000, "column_number",
          c.title + " numbers the rows, so it holds numbers of up to 15 digits, and " + v.text
            + " is longer. Keep a longer identifier in a text column.")
      }
      try require(v.text.utf8.count <= 1_000_000, "cell_limit", "Cell is too large.")
      switch c.type {
      case "decimal": _ = try Numbers.decimal(v.text)
      case "boolean":
        try require(
          ["true", "false"].contains(v.text.lowercased()), "boolean",
          "Use true or false for \(c.title).")
      case "date": _ = try BusinessTime.normalized(v.text)
      default: break
      }
    }
  }
  @discardableResult public func editRows(
    _ datasetID: String, edits: [RowEdit], expectedRevision: Int? = nil,
    token: String = identifier(), actor: ChangeActor? = nil
  ) throws -> TableEdit {
    try require(
      !edits.isEmpty && edits.count <= 10_000 && Set(edits.map(\.id)).count == edits.count,
      "paste_limit", "An edit needs 1 to 10,000 distinct rows.")
    let request: Value = .object([
      "dataset": .string(datasetID), "edits": try encoded(edits),
      "expectedRevision": expectedRevision.map { .number(Double($0)) } ?? .null,
    ])
    return try mutation(
      "edit_rows", token: token, request: request, expected: expectedRevision, actor: actor,
      reading: { result in
        TableEdit(
          id: result["id"].text, items: try result["items"].array.map { try item($0.text) })
      },
      {
        try applyRows(datasetID, edits: edits, request: request)
      })
  }
  func applyRows(
    _ datasetID: String, edits: [RowEdit], request: Value, proposalID: String? = nil,
    deferSheetCalculation: Bool = false
  )
    throws -> Value
  {
    try validateDecisionActor(db.changes?.actor ?? .programmatic("SevraCore.editRows"))
    try require(
      !edits.isEmpty && edits.count <= 10_000 && Set(edits.map(\.id)).count == edits.count,
      "paste_limit", "An edit needs distinct rows within the edit limit.")
    let table = try dataset(datasetID)
    try require(
      !table.archived, "archived_dataset", "Restore this archived table before editing its rows.")
    let evidence = try insertItem(
      category: "source", kind: "correction", title: "Edit \(table.title)",
      text: (db.changes?.actor.label ?? "The calling program")
        + " updated \(edits.count) table rows.",
      data: try decisionData(nil, additional: request.object), meaning: "actual",
      status: "accepted", scenario: "actual", inputs: decisionInputs(),
      transformation: "decision-table-edit-v2")
    var ids: [String] = []
    let recalculating = try recalculatingColumns(datasetID)
    var edited: [String: [String: Value]] = [:]
    for edit in edits { edited[try item(edit.id).logicalID] = edit.values }
    // Recalculation reads the table, so it runs before a Unique column takes these rows out of it.
    var formulas =
      deferSheetCalculation ? nil : try sheetFormulaChanges(after: datasetID, pending: edited)
    try prepareManagedRowEdits(datasetID, exactIDs: edits.map(\.id))
    for edit in edits {
      let old = try item(edit.id)
      try require(
        try db.scalar(
          "SELECT count(*) FROM dataset_rows WHERE dataset_id=? AND logical_id=?",
          [.string(datasetID), .string(old.logicalID)]
        ).int == 1, "row", "Row does not belong to this table.")
      try validateValues(edit.values, columns: table.columns)
      for c in table.columns where c.formula != nil {
        try require(
          edit.values[c.id] == old.data.object[c.id], "calculated_cell",
          "Edit the formula or its inputs, not its calculated value.")
      }
      for column in recalculating[old.logicalID] ?? [] {
        try require(
          edit.values[column] == old.data.object[column], "calculated_cell",
          "This cell comes from an Excel formula. Edit the cells it reads instead.")
      }
      var values = edit.values
      let recalculated = formulas?.cells.removeValue(forKey: old.logicalID) ?? [:]
      for (column, text) in recalculated { values[column] = .string(text) }
      let new = try insertItem(
        category: "record", kind: old.kind, title: old.title,
        text: values.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value.text)" }.joined(
          separator: "\n"), data: .object(values), meaning: old.meaning, status: old.status,
        scenario: old.scenario,
        inputs: [old.id, evidence] + (proposalID.map { [$0] } ?? [])
          + (recalculated.isEmpty ? [] : formulas.map { [$0.plan] } ?? []),
        transformation: "table-edit-v1",
        supersedes: old.id)
      ids.append(new)
    }
    try applySheetFormulaChanges(formulas)
    if !deferSheetCalculation { tablesWithChangedRows = [] }
    let change = identifier()
    try db.execute(
      "INSERT INTO table_changes VALUES(?,?,?,?,?)",
      [
        .string(change), .string(datasetID), .string(try encoded(edits.map(\.id)).json()),
        .string(try encoded(ids).json()), .string(timestamp()),
      ])
    return .object(["id": .string(change), "items": .array(ids.map(Value.string))])
  }
  /// Changes the columns in `values`, and only those. Clearing one takes an explicit null.
  @discardableResult public func editRow(
    _ id: String, values: [String: Value], expectedRevision: Int? = nil,
    token: String = identifier(), actor: ChangeActor? = nil
  ) throws -> Item {
    try require(!values.isEmpty, "empty_edit", "Name at least one column to change.")
    let (datasetID, row) = try synchronized {
      let row = try item(id)
      return (
        try db.scalar(
          "SELECT dataset_id FROM dataset_rows WHERE logical_id=?", [.string(row.logicalID)]
        ).text, row
      )
    }
    try require(!datasetID.isEmpty, "row", "This is not a table row.")
    let current = Self.activeValues(row.data.object, columns: try dataset(datasetID).columns)
    return try editRows(
      datasetID,
      edits: [RowEdit(id: id, values: current.merging(values) { _, new in new })],
      expectedRevision: expectedRevision, token: token, actor: actor
    ).items[0]
  }
  @discardableResult public func undoTableChange(
    _ id: String, actor: ChangeActor? = nil
  ) throws -> TableEdit {
    let change = try synchronized {
      try db.execute("SELECT * FROM table_changes WHERE id=?", [.string(id)]).first
    }
    guard let change else { throw SevraError("undo", "No such table change.") }
    let edits = try restoringEdits(
      change["dataset_id"]!.text, before: change["before_ids"]!.text,
      after: change["after_ids"]!.text)
    return try editRows(change["dataset_id"]!.text, edits: edits, actor: actor)
  }
  /// The edits that put a table change back. Recalculation restores formula cells from the inputs
  /// these restore, so those cells stay as they are until then.
  private func restoringEdits(_ datasetID: String, before: String, after: String) throws
    -> [RowEdit]
  {
    let columns = try dataset(datasetID).columns
    let recalculating = try recalculatingColumns(datasetID)
    return try zip(try Value.parse(before).array, try Value.parse(after).array).map { old, new in
      let current = try item(new.text)
      var values = Self.activeValues(try item(old.text).data.object, columns: columns)
      for column in recalculating[current.logicalID] ?? [] {
        values[column] = current.data.object[column]
      }
      return RowEdit(id: new.text, values: values)
    }
  }
  @discardableResult public func undoItem(
    _ id: String, token: String = identifier(), cancellation: Cancellation = .init(),
    actor: ChangeActor = .programmatic("SevraCore.undo")
  ) throws -> Item {
    // Undo of a reviewed update puts back as many rows as accepting it replaced.
    return try mutation(
      "undo", token: token, request: .string(id), cancellation: cancellation, actor: actor,
      deadlineSeconds: 30,
      reading: { try item($0.text) },
      {
        try validateDecisionActor(actor)
        let current = try item(id)
        guard let prior = current.supersedes else {
          throw SevraError("undo", "No previous version exists.")
        }
        if current.kind == "row",
          let table = try db.scalar(
            "SELECT dataset_id FROM dataset_rows WHERE logical_id=?", [.string(current.logicalID)]
          ).string
        {
          try require(
            !(try dataset(table).archived), "archived_dataset",
            "Restore this archived table before undoing an edit to its rows.")
        }
        var old = try item(prior)
        var restoredStatus =
          current.status == "accepted" && old.status == "draft" ? "rejected" : old.status
        if current.status == "accepted", old.status == "draft" {
          let declinedCorrection =
            try db.scalar(
              "SELECT EXISTS(SELECT 1 FROM lineage WHERE child=? AND transformation='withdraw-draft-v1')",
              [.string(current.id)]
            ).int == 1
          if declinedCorrection {
            restoredStatus = "draft"
          } else if let settled = try settledVersion(current.logicalID, before: old.version),
            settled.status == "accepted"
          {
            old = settled
            restoredStatus = "accepted"
          }
        }
        var restoredData = old.data
        if current.kind == "table-intake-update", current.data["afterFingerprint"].string != nil {
          restoredData = try restoreTableIntake(current, cancellation: cancellation)
        }
        if current.kind == "table-creation", let datasetID = current.data["datasetID"].string {
          _ = try applyDatasetDefinition(
            datasetID, title: nil, columns: nil,
            archived: current.status == "accepted", request: .object(["undo": .string(current.id)]))
          var values = old.data.object
          values["datasetID"] = .string(datasetID)
          restoredData = .object(values)
        }
        if current.kind == "table-change", let change = current.data["tableChangeID"].string {
          guard
            let row = try db.execute("SELECT * FROM table_changes WHERE id=?", [.string(change)])
              .first
          else { throw SevraError("undo", "The accepted table change is missing.") }
          let edits = try restoringEdits(
            row["dataset_id"]!.text, before: row["before_ids"]!.text, after: row["after_ids"]!.text)
          let inverse = try applyRows(
            row["dataset_id"]!.text, edits: edits, request: .object(["undo": .string(change)]),
            proposalID: current.id)
          var values = old.data.object
          values["tableChangeID"] = inverse["id"]
          restoredData = .object(values)
        }
        let evidence = try insertItem(
          category: "source", kind: "decision", title: "Undo \(current.title)",
          text: actor.label + " requested restoration of the prior version.",
          data: try decisionData(id), meaning: "actual", status: "accepted",
          scenario: "actual", inputs: [current.id], transformation: "decision-undo-v2",
          controlInputs: decisionInputs())
        let restored = try insertItem(
          category: current.category, kind: current.kind, title: old.title, text: old.text,
          data: restoredData, meaning: old.meaning,
          status: restoredStatus,
          scenario: old.scenario, inputs: [current.id, prior, old.id, evidence],
          transformation: "undo-v1",
          assetID: old.assetID, supersedes: current.id, referenceOrigin: old.id)
        return .string(restored)
      })
  }
  public func setColumns(
    _ id: String, columns: [Column], expectedVersion: Int? = nil,
    actor: ChangeActor? = nil
  ) throws {
    let base = try datasetDefinition(id)
    _ = try updateDatasetDefinition(
      id, expectedVersion: expectedVersion ?? base.version,
      expectedDefinitionID: base.id, columns: columns, actor: actor)
  }
  public func exportCSV(_ id: String, to destination: URL, cancellation: Cancellation = .init())
    throws
  {
    let fm = FileManager.default
    try require(
      !fm.fileExists(atPath: destination.path), "exists", "Export destination already exists.")
    let snapshotURL = fm.temporaryDirectory.appendingPathComponent(
      "sevra-csv-snapshot-" + identifier())
    let stage = destination.deletingLastPathComponent().appendingPathComponent(
      ".sevra-csv-" + identifier())
    try fm.createDirectory(at: snapshotURL, withIntermediateDirectories: true)
    defer {
      try? fm.removeItem(at: snapshotURL)
      try? fm.removeItem(at: stage)
    }
    try synchronized {
      try db.backup(
        to: snapshotURL.appendingPathComponent("workbook.sqlite"), cancellation: cancellation)
      try fm.copyItem(
        at: url.appendingPathComponent("manifest.json"),
        to: snapshotURL.appendingPathComponent("manifest.json"))
    }
    let snapshot = try Workbook(snapshotURL)
    let table = try snapshot.dataset(id)
    fm.createFile(atPath: stage.path, contents: nil)
    let file = try FileHandle(forWritingTo: stage)
    defer { try? file.close() }
    try file.write(contentsOf: Data(CSV.encode([table.columns.map(\.title)]).utf8))
    var offset = 0
    while true {
      try cancellation.check()
      let batch = try snapshot.rows(id, offset: offset, limit: 1000)
      if batch.isEmpty { break }
      try autoreleasepool {
        let output = batch.map { row in
          let values = snapshot.calculatedValues(row, columns: table.columns)
          return table.columns.map { column -> String in
            let text = values[column.id]?.text ?? ""
            // A cell of text that begins as a formula would run when the file is opened in a
            // spreadsheet. A leading apostrophe keeps it text there.
            return text.hasPrefix("=") || text.hasPrefix("@") ? "'" + text : text
          }
        }
        try file.write(contentsOf: Data(CSV.encode(output).utf8))
      }
      offset += batch.count
    }
    try file.synchronize()
    try file.close()
    try fm.moveItem(at: stage, to: destination)
  }

}

extension Workbook {
  /// A1 denotes the first data cell, excluding display headings. Stable ordinal order
  /// determines addresses; filtering and sorting a view do not move formula references.
  public func cellValue(_ datasetID: String, address: String) throws -> String {
    try synchronized {
      let table = try dataset(datasetID)
      var visiting = Set<String>()
      var cache: [String: Decimal] = [:]
      var reads = 0
      func resolve(_ address: String) throws -> Decimal {
        let (column, row) = try CellReference.parse(address)
        let key = "\(column):\(row)"
        if let cached = cache[key] { return cached }
        try require(
          !visiting.contains(key), "formula_cycle", "Cell dependency cycle at \(address).")
        try require(
          column < table.columns.count && row < table.rowCount, "cell",
          "Cell \(address) is outside this table.")
        reads += 1
        try require(
          reads <= 10_000, "formula_limit", "Calculation exceeds its 10,000-cell read budget.")
        try require(visiting.count < 128, "formula_limit", "Cell dependency depth exceeds 128.")
        visiting.insert(key)
        defer { visiting.remove(key) }
        guard let item = try rows(datasetID, offset: row, limit: 1).first else {
          throw SevraError("cell", "Cell row is missing.")
        }
        let c = table.columns[column]
        let result: Decimal
        if let formula = c.formula {
          let value = try Numbers.calculate(
            formula,
            values: item.data.object.filter { entry in
              !table.columns.contains { $0.id == entry.key && $0.formula != nil }
            },
            units: { Self.unit(of: $0, columns: table.columns) }
          ) { name in
            if let index = table.columns.firstIndex(where: { $0.id == name }) {
              return try resolve(Self.spreadsheetColumn(index) + String(row + 1))
            }
            return try resolve(name)
          }
          result = try Numbers.decimal(value)
        } else {
          let value = item.data[c.id]
          try require(
            value != .null && !value.text.isEmpty, "missing_value", "Cell \(address) is unknown.")
          result = try Numbers.decimal(value.text)
        }
        cache[key] = result
        return result
      }
      return try Numbers.string(resolve(address))
    }
  }
}
