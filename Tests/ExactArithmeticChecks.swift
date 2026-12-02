import Foundation

@testable import SevraCore

/// Arithmetic in chat `sql` on the numbers as written, and the narrow rewrite that gets it.
func checkExactArithmetic(at root: URL) {
  func sql(_ b: Workbook, _ statements: String...) throws -> Value {
    try b.chatSQL(statements: statements, readOnly: false, token: identifier(), requestSourceID: nil)
  }
  func rows(_ result: Value) -> [[String]] {
    result["results"].array.last!["rows"].array.map {
      $0.array.map { $0 == .null ? "NULL" : $0.text }
    }
  }

  check("arithmetic is rewritten only where the whole expression can be read") {
    let cases: [(String, String?)] = [
      ("SELECT a + b FROM t", "SELECT sevra_add(a, b) FROM t"),
      ("SELECT a + b * c - d FROM t", "SELECT sevra_sub(sevra_add(a, sevra_mul(b, c)), d) FROM t"),
      ("SELECT a / b / c, a % b * c FROM t", "SELECT sevra_div(sevra_div(a, b), c), sevra_mul((a % b), c) FROM t"),
      ("SELECT (a + b) * c FROM t", "SELECT sevra_mul((sevra_add(a, b)), c) FROM t"),
      ("SELECT -a + b, - 1 FROM t", "SELECT sevra_add(-a, b), - 1 FROM t"),
      ("SELECT count(*) - 1, t.*, * FROM t", "SELECT sevra_sub(count(*), 1), t.*, * FROM t"),
      ("SELECT sum(a * b) / count(*) FROM t", "SELECT sevra_div(sum(sevra_mul(a, b)), count(*)) FROM t"),
      ("SELECT a || b + c, a + b COLLATE nocase FROM t",
        "SELECT sevra_add(a || b, c), sevra_add(a, b COLLATE nocase) FROM t"),
      ("SELECT sum(a) OVER (ORDER BY b) - 1, sum(a) FILTER (WHERE b > 0) * 2 FROM t",
        "SELECT sevra_sub(sum(a) OVER (ORDER BY b), 1), sevra_mul(sum(a) FILTER (WHERE b > 0), 2) FROM t"),
      ("SELECT CASE WHEN a THEN b + 1 ELSE c END * 2 FROM t",
        "SELECT sevra_mul(CASE WHEN a THEN sevra_add(b, 1) ELSE c END, 2) FROM t"),
      ("SELECT a -- first\n + b FROM t", "SELECT sevra_add(a, b) FROM t"),
      ("SELECT 'a + b', \"a + b\", date(d, '-1 day') FROM t", nil),
      ("UPDATE t SET a = a * 1.05 WHERE b - 1 > :low + 0.5",
        "UPDATE t SET a = sevra_mul(a, 1.05) WHERE sevra_sub(b, 1) > sevra_add(:low, 0.5)"),
      ("SELECT a FROM t WHERE b BETWEEN 0.1 + 0.2 AND c - 1 ORDER BY a * b DESC LIMIT 2 + 1",
        "SELECT a FROM t WHERE b BETWEEN sevra_add(0.1, 0.2) AND sevra_sub(c, 1) ORDER BY sevra_mul(a, b) DESC LIMIT sevra_add(2, 1)"),
      // A column named by a keyword cannot be read as a value, so its expression is left alone.
      ("SELECT key * 2 + a, a + b * key, a - key FROM t", nil),
      // A table's shape is never rewritten: a computed column keeps its formula as written.
      ("CREATE TABLE u AS SELECT a + b FROM t", nil),
      ("ALTER TABLE t ADD COLUMN s REAL AS (a * b)", nil),
      ("SELECT a + 'it''s -- not a comment' FROM t", "SELECT sevra_add(a, 'it''s -- not a comment') FROM t"),
      ("SELECT a + b -- no line end", nil),
      ("SELECT a + /* open", nil),
    ]
    for (written, expected) in cases {
      let got = ExactArithmetic.rewritten(written)
      try expect(got == expected, written + " -> " + (got ?? "nil"))
    }
  }

  check("sql arithmetic works on numbers as written and agrees with SQLite on whole numbers") {
    let b = try Workbook.create(at: root.appendingPathComponent("ExactArithmetic.sevra"), title: "Exact")
    _ = try sql(
      b, "CREATE TABLE lines (item TEXT, qty REAL, unit_price REAL, line_total REAL, code TEXT)",
      "INSERT INTO lines VALUES ('a', 3, 0.1, 0.3, '5'), ('b', 3, 1.1, 3.3, 'x'), ('c', 1, 1000000.1, 0.1, NULL)")
    try expect(
      rows(try sql(b, "SELECT 0.1 + 0.2 = 0.3, 0.3 - 0.2 - 0.1, 1.1 * 3 = 3.3, 0.1 * 3 / 3 = 0.1, 1e-7 + 2e-7 = 3e-7"))
        == [["1", "0", "1", "1", "1"]])
    // A reconciliation reports only the row that really differs, and close numbers that
    // cancel keep their digits.
    try expect(rows(try sql(b, "SELECT item FROM lines WHERE qty * unit_price <> line_total")) == [["c"]])
    try expect(rows(try sql(b, "SELECT unit_price - 1000000 FROM lines WHERE item = 'c'")) == [["0.1"]])
    try expect(
      rows(try sql(b, "SELECT qty * unit_price, count(*) FROM lines GROUP BY qty * unit_price ORDER BY 1"))
        == [["0.3", "1"], ["3.3", "1"], ["1000000.1", "1"]])
    // The result columns keep the names of what was written.
    try expect(
      try sql(b, "SELECT qty * unit_price, qty + 1 AS more FROM lines LIMIT 1")["results"].array[0]["columns"]
        == .array([.string("qty * unit_price"), .string("more")]))
    // A statement the rewrite would break runs as written.
    try expect(
      rows(try sql(b, "SELECT \"qty * unit_price\" FROM (SELECT qty * unit_price FROM lines) ORDER BY 1")).count == 3)
    _ = try sql(b, "UPDATE lines SET line_total = qty * unit_price WHERE item = 'c'")
    try expect(rows(try sql(b, "SELECT count(*) FROM lines WHERE line_total = qty * unit_price")) == [["3"]])

    // Whatever has no fraction to lose gives what SQLite gives: whole numbers, their
    // division and overflow, NULL, division by zero, and text read as a number.
    let same = [
      "SELECT 7 / 2, 7 / 2.0, -7 / 2, 7 % 4, 2 - 3 - 4, 100 / 10 / 5, 3 * (2 + 4) - 10 / 4",
      "SELECT 1 / 0, 1.5 / 0, 1 + NULL, NULL * 2, 9223372036854775807 + 1, -9223372036854775807 - 2",
      "SELECT code + 1, code * 2, '12abc' + 1, 'abc' - 1, '1.5' * 2 FROM lines ORDER BY item",
      "SELECT count(*) - 1, sum(qty) * 2, max(qty) - min(qty), qty * 2 + 1 FROM lines GROUP BY item ORDER BY item",
      "SELECT item || '-' || qty * 2, length(item) + 1, -qty + 1, +qty - 1 FROM lines ORDER BY item",
      "SELECT item, sum(qty) OVER (ORDER BY item) - 1, CASE WHEN qty > 1 THEN qty * 2 ELSE qty - 1 END FROM lines ORDER BY item",
    ]
    for statement in same {
      SQLScratch.exactArithmetic = false
      let plain = try? sql(b, statement)
      SQLScratch.exactArithmetic = true
      let exact = try sql(b, statement)
      try expect(plain?["results"] == exact["results"], statement)
    }
    try expect(try b.verify()["ok"] == .bool(true))
  }
}
