import Foundation

extension Workbook {
  private static func searchWords(_ query: String) throws -> [String] {
    try require(query.utf8.count <= 2048, "query_limit", "Search is limited to 2048 bytes.")
    // Marks count as alphanumeric, but the index has no token for a term of marks alone, such as
    // the variation selector in an emoji, and an empty term would leave no hits at all.
    return Array(
      query.components(separatedBy: CharacterSet.alphanumerics.inverted)
        .filter { term in
          term.unicodeScalars.contains { !CharacterSet.nonBaseCharacters.contains($0) }
        }
        .prefix(24))
  }
  static func searchTerms(_ query: String) throws -> String {
    try searchWords(query).map { "\"" + $0 + "\"*" }.joined(separator: " AND ")
  }
  /// Scripts written without spaces between words.
  static func isUnspaced(_ word: String) -> Bool {
    word.unicodeScalars.contains {
      switch $0.value {
      case 0x0E00...0x0E7F, 0x3040...0x30FF, 0x3400...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF,
        0x20000...0x3FFFF:
        return true
      default: return false
      }
    }
  }
  /// The index holds a run of such text as one word, and a term from inside it is no prefix of
  /// that word. The index's own word list names the runs that hold the term. Only a query with
  /// such a term reads that list.
  func searchTerms(_ query: String, in index: String) throws -> String {
    let words = try Self.searchWords(query)
    guard words.contains(where: Self.isUnspaced) else { return try Self.searchTerms(query) }
    try db.execute(
      "CREATE VIRTUAL TABLE IF NOT EXISTS temp.\(index)_words USING fts5vocab(main,\(index),row)")
    return try words.map { word in
      let prefix = "\"" + word + "\"*"
      guard Self.isUnspaced(word) else { return prefix }
      let runs = try db.execute(
        "SELECT term FROM temp.\(index)_words WHERE instr(term,?)>0 LIMIT 64", [.string(word)])
      return "(" + ([prefix] + runs.map { "\"" + $0["term"]!.text + "\"" }).joined(separator: " OR ")
        + ")"
    }.joined(separator: " AND ")
  }
  func insertChunks(_ item: String, title: String, chunks: [Chunk]) throws {
    let metadata = try self.item(item)
    let current =
      try db.scalar("SELECT count(*) FROM heads WHERE item_id=?", [.string(item)]).int == 1
    var inserted = 0
    for chunk in chunks {
      let characters = Array(chunk.text)
      let total = max(1, characters.count)
      for start in stride(from: 0, to: total, by: 2400) {
        let end = min(characters.count, start + 2800)
        let body = start < end ? String(characters[start..<end]) : ""
        inserted += 1
        try db.execute(
          "INSERT INTO chunks(item_id,title,body,locator,is_current,kind,meaning,status,scenario) VALUES(?,?,?,?,?,?,?,?,?)",
          [
            .string(item), .string(title), .string(body),
            .string(chunk.locator + "; offset=\(start)"), .bool(current), .string(metadata.kind),
            .string(metadata.meaning), .string(metadata.status), .string(metadata.scenario),
          ])
      }
    }
    if inserted > 1 {
      try db.execute(
        "INSERT INTO meta VALUES('has_multichunk','1') ON CONFLICT(key) DO UPDATE SET value='1'")
    }
  }
}
extension Workbook {
  public func index(
    _ id: String, chunks: [Chunk], state: String = "ready", detail: String = "",
    parser: String = "native-v1", cancellation: Cancellation = .init(),
    expectedAttemptID: String? = nil
  ) throws {
    // A spreadsheet indexes one chunk per row, so the largest file needs more than the default.
    _ = try mutation(
      "index", request: .string(id), cancellation: cancellation, deadlineSeconds: 30
    ) {
      try insertIndex(
        id, chunks: chunks, state: state, detail: detail, parser: parser,
        cancellation: cancellation, expectedAttemptID: expectedAttemptID)
      return .string(id)
    }
  }

  /// Trusted transactional body shared with workflow publication. Call only
  /// inside the ordinary captured mutation; never nest public index/extract.
  func insertIndex(
    _ id: String, chunks: [Chunk], state: String, detail: String, parser: String,
    cancellation: Cancellation, expectedAttemptID: String?
  ) throws {
    if let expectedAttemptID {
      try require(
        try db.scalar("SELECT attempt_id FROM extraction_attempts WHERE item_id=?", [.string(id)])
          .text == expectedAttemptID,
        "stale_extraction", "A newer extraction attempt owns this file's current index.")
    } else {
      try db.execute("DELETE FROM extraction_attempts WHERE item_id=?", [.string(id)])
    }
    let record = try item(id)
    try db.execute("DELETE FROM chunks WHERE item_id=?", [.string(id)])
    try insertChunks(id, title: record.title, chunks: chunks.isEmpty ? [Chunk("")] : chunks)
    try db.execute(
      "INSERT INTO extraction VALUES(?,?,?,?,?) ON CONFLICT(item_id) DO UPDATE SET state=excluded.state,detail=excluded.detail,parser=excluded.parser,updated=excluded.updated",
      [.string(id), .string(state), .string(detail), .string(parser), .string(timestamp())])
    try captureFileReferences(
      id, chunks: chunks, state: state, detail: detail, parser: parser, cancellation: cancellation
    )
  }
  public func extractionStatus(_ id: String) throws -> Value {
    try synchronized {
      Extractor.displayStatus(
        try db.execute("SELECT * FROM extraction WHERE item_id=?", [.string(id)]).first ?? [:])
    }
  }
  public func search(
    _ query: String, kind: String? = nil, meaning: String? = nil, historical: Bool = false,
    limit: Int = 30, offset: Int = 0, cursor: String? = nil, status: String? = nil,
    scenario: String? = nil, cancellation: Cancellation = .init(),
    deadlineSeconds: TimeInterval = 3,
    businessOnly: Bool = false
  ) throws -> SearchPage {
    try synchronized {
      try db.budget(cancellation: cancellation, seconds: deadlineSeconds) {
        try db.readTransaction {
          let terms = try searchTerms(query, in: "search_fts")
          let count = min(max(limit, 1), 100)
          let skip = min(max(offset, 0), 10_000)
          let rev = try revision()
          let journal = try db.execute(
            "SELECT rowid,id,revision FROM operations ORDER BY rowid DESC LIMIT 1"
          ).first
          let identity = try Value.object([
            "q": .string(query), "kind": kind.map(Value.string) ?? .null,
            "meaning": meaning.map(Value.string) ?? .null, "historical": .bool(historical),
            "status": status.map(Value.string) ?? .null,
            "scenario": scenario.map(Value.string) ?? .null,
            "businessOnly": .bool(businessOnly),
          ]).json()
          var afterRank: Value = .null
          var afterID: Value = .number(0)
          if let cursor {
            guard cursor.utf8.count <= 8192, let data = Data(base64Encoded: cursor),
              let token = try? Value.parse(String(decoding: data, as: UTF8.self))
            else { throw SevraError("cursor", "Invalid search cursor.") }
            try require(
              token["query"].text == identity
                && searchCursorIsCurrent(token, revision: rev, journal: journal), "stale_cursor",
              "The workbook or query changed. Start a fresh search.")
            guard case .number(let rank) = token["rank"], rank.isFinite, let id = token["id"].int
            else {
              throw SevraError("cursor", "Invalid cursor position.")
            }
            afterRank = .number(rank)
            afterID = .number(Double(id))
          }
          let incomplete =
            try db.scalar(
              "SELECT count(*) FROM extraction e JOIN heads h ON h.item_id=e.item_id WHERE state!='ready'"
            ).int ?? 0
          if terms.isEmpty {
            return SearchPage(hits: [], incomplete: incomplete, nextOffset: nil, nextCursor: nil)
          }
          // A row deleted from its table, or a row of a removed table, is history. An ordinary
          // search must not hand it back as if it were still in the workbook. A search that
          // names a status, or asks for history, still reaches it.
          let current =
            historical
            ? ""
            : " AND c.is_current=1 "
              + (status == nil
                ? " AND NOT (c.kind='row' AND c.status='rejected') AND NOT (c.kind='row' AND EXISTS (SELECT 1 FROM items i JOIN dataset_rows r ON r.logical_id=i.logical_id JOIN datasets d ON d.id=r.dataset_id WHERE i.id=c.item_id AND d.archived=1)) "
                : "")
          // Ordinary searches show workbook evidence. Owners can deliberately
          // inspect a technical kind; agent business scope remains restrictive.
          var filters = kind == nil ? " AND c.kind NOT IN (\(Item.technicalKindSQL)) " : ""
          if businessOnly { filters += " AND c.kind NOT IN (\(Item.technicalKindSQL)) " }
          var filtersArgs: [Value] = []
          for (column, value) in [
            ("kind", kind), ("meaning", meaning), ("status", status), ("scenario", scenario),
          ] {
            if let value {
              filters += " AND c.\(column)=?"
              filtersArgs.append(.string(value))
            }
          }
          let lexical =
            "SELECT c.id,c.item_id,bm25(search_fts,8,1) AS score FROM search_fts JOIN chunks c ON c.id=search_fts.rowid WHERE search_fts MATCH ? \(current) \(filters)"
          var args: [Value] = [.string(terms)] + filtersArgs
          var filename = ""
          if query.count >= 3 {
            filename =
              " SELECT c.id,c.item_id,-0.5 AS score FROM names_fts JOIN chunks c ON c.id=names_fts.rowid WHERE names_fts MATCH ? \(current) \(filters)"
            args +=
              [.string("\"" + query.replacingOccurrences(of: "\"", with: "\"\"") + "\"")]
              + filtersArgs
          }
          // The minimum aggregate keeps the matching passage associated with its best score.
          // Keyset pagination is revision-bound so edits cannot silently skip/repeat evidence.
          let multi = try db.scalar("SELECT value FROM meta WHERE key='has_multichunk'").text == "1"
          let merged =
            filename.isEmpty
            ? "SELECT * FROM lexical"
            : "SELECT * FROM lexical UNION ALL SELECT * FROM (\(filename)) named WHERE NOT EXISTS(SELECT 1 FROM lexical l WHERE l.id=named.id)"
          let evidence =
            multi
            ? "SELECT id,item_id,min(score) AS score FROM candidates GROUP BY item_id"
            : "SELECT * FROM candidates"
          let sql =
            "WITH lexical AS MATERIALIZED (\(lexical)), candidates AS (\(merged)), evidence AS (\(evidence)), selected AS (SELECT * FROM evidence WHERE (? IS NULL OR score>? OR (score=? AND id>?)) ORDER BY score,id LIMIT ? OFFSET ?) SELECT selected.*,c.title,substr(c.body,1,240) AS snippet,c.locator FROM selected JOIN chunks c ON c.id=selected.id ORDER BY selected.score,selected.id"
          args += [
            afterRank, afterRank, afterRank, afterID, .number(Double(count + 1)),
            .number(Double(cursor == nil ? skip : 0)),
          ]
          let rows = try db.execute(sql, args)
          let snippets = try searchSnippets(
            rows.prefix(count).compactMap { $0["id"]?.int }, terms: terms)
          let hits = try rows.prefix(count).map { r -> SearchHit in
            guard let id = r["id"]?.int, let rank = Double(r["score"]?.text ?? ""), rank.isFinite
            else {
              throw SevraError("integrity", "Invalid search index row.")
            }
            return SearchHit(
              id: id, itemID: r["item_id"]!.text, title: r["title"]!.text,
              snippet: snippets[id] ?? r["snippet"]!.text,
              locator: r["locator"]!.text, rank: rank)
          }
          var next: String?
          if rows.count > count, let last = hits.last {
            next = Data(
              try Value.object([
                "query": .string(identity), "revision": .number(Double(rev)),
                "rank": .number(last.rank), "id": .number(Double(last.id)),
                "journal": journal.map(Value.object) ?? .null,
              ]).json().utf8
            ).base64EncodedString()
          }
          return SearchPage(
            hits: hits, incomplete: incomplete, nextOffset: next == nil ? nil : skip + count,
            nextCursor: next)
        }
      }
    }
  }

  /// Reuse one FTS cursor for nearby hits. Equality/IN on rowid makes SQLite
  /// reopen the full-text query for every hit; unary + keeps membership as a
  /// filter while the ordinary bounds still seek through the FTS index. Cap each
  /// span so sparse hits cannot force an unbounded scan between their IDs.
  private func searchSnippets(_ ids: [Int], terms: String) throws -> [Int: String] {
    let sorted = ids.sorted()
    var snippets: [Int: String] = [:]
    var start = 0
    while start < sorted.count {
      var end = start + 1
      while end < sorted.count && sorted[end] - sorted[start] < 4096 { end += 1 }
      let group = sorted[start..<end]
      let placeholders = Array(repeating: "?", count: group.count).joined(separator: ",")
      let rows = try db.execute(
        "SELECT rowid AS id,snippet(search_fts,1,'','',' … ',36) AS snippet FROM search_fts WHERE search_fts MATCH ? AND rowid>=? AND rowid<=? AND +rowid IN (\(placeholders))",
        [.string(terms), .number(Double(sorted[start])), .number(Double(sorted[end - 1]))]
          + group.map { .number(Double($0)) })
      for row in rows {
        if let id = row["id"]?.int, let snippet = row["snippet"]?.string { snippets[id] = snippet }
      }
      start = end
    }
    return snippets
  }

  /// Receipt persistence and context maintenance cannot change business ranking.
  /// Inspect only a bounded indexed journal suffix; every unknown mutation refuses
  /// continuation. Legacy cursors keep their strict whole-workbook revision check.
  func searchCursorIsCurrent(
    _ cursor: Value, revision: Int, journal: [String: Value]?
  ) throws -> Bool {
    if cursor["revision"].int == revision { return true }
    guard let previousRevision = cursor["revision"].int,
      let anchor = cursor["journal"]["rowid"].int,
      let identity = cursor["journal"]["id"].string,
      let latest = journal?["rowid"]?.int,
      journal?["revision"]?.int == revision,
      previousRevision < revision, anchor > 0, latest >= anchor, latest - anchor <= 4096
    else { return false }
    guard
      try db.scalar(
        "SELECT revision FROM operations WHERE rowid=? AND id=?",
        [.number(Double(anchor)), .string(identity)]
      ).int == previousRevision
    else { return false }
    return try db.scalar(
      "SELECT EXISTS(SELECT 1 FROM operations WHERE rowid>? AND kind NOT IN ('message','tool_prepare','tool_complete','context_checkpoint') LIMIT 1)",
      [.number(Double(anchor))]
    ).int == 0
  }

  public func readChunks(_ id: String, offset: Int = 0, limit: Int = 8) throws -> [Value] {
    try synchronized {
      try db.execute(
        "SELECT id,body,locator FROM chunks WHERE item_id=? ORDER BY id LIMIT ? OFFSET ?",
        [.string(id), .number(Double(min(max(limit, 1), 12))), .number(Double(max(offset, 0)))]
      ).map(Value.object)
    }
  }
  public func rebuildSearch(cancellation: Cancellation = .init()) throws {
    _ = try mutation("rebuild_search", cancellation: cancellation, deadlineSeconds: .infinity) {
      try db.execute(
        "UPDATE chunks SET is_current=EXISTS(SELECT 1 FROM heads h JOIN items i ON i.id=h.item_id WHERE h.item_id=chunks.item_id AND i.kind<>'removal' AND NOT "
          + Workbook.removedSQL("i.logical_id") + ")")
      try db.execute("INSERT INTO search_fts(search_fts) VALUES('rebuild')")
      try db.execute("INSERT INTO names_fts(names_fts) VALUES('rebuild')")
      try db.execute("INSERT INTO message_fts(message_fts) VALUES('rebuild')")
      try db.execute("INSERT INTO definition_fts(definition_fts) VALUES('rebuild')")
      return .bool(true)
    }
  }
}

extension Workbook {
  public func searchFacets() throws -> Value {
    try synchronized {
      var result: [String: Value] = [:]
      for key in ["kind", "meaning", "status", "scenario"] {
        result[key] = .array(
          try db.execute("SELECT DISTINCT \(key) AS value FROM items ORDER BY \(key) LIMIT 100").map
          { $0["value"] ?? .null })
      }
      return .object(result)
    }
  }
}
