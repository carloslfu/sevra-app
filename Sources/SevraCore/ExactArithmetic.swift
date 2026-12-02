import CSQLite
import Foundation

/// SQLite's `+ - * /` work on binary numbers, so `0.1 + 0.2 = 0.3` is false there and a check
/// such as `quantity * unit_price <> line_total` reports rows that agree to the cent. SQLite
/// has no way to replace its operators. Here a statement's arithmetic is rewritten into calls
/// of four functions that compute on the numbers as they are written, the way `round` and
/// `sum` already do.
///
/// The rewrite is deliberately narrow. It changes only a run of operands joined by `+ - * / %`
/// that it can read from end to end and that sits between tokens which cannot bind tighter
/// than arithmetic. Anything else is left as written, and the caller keeps the original
/// statement whenever the rewritten one does not prepare. A statement is never refused or
/// given another meaning because of this file: the worst case is binary arithmetic, as before.
enum ExactArithmetic {
  // MARK: Tokens

  private enum Kind { case trivia, string, quoted, number, word, parameter, symbol }
  private struct Token {
    let kind: Kind
    let text: String
    /// Upper-cased for a word, the text itself for a symbol, empty otherwise.
    let key: String
    let keyword: Bool
  }

  private static let symbols = [
    "->>", "||", "->", "<<", ">>", "<=", ">=", "==", "!=", "<>",
    "+", "-", "*", "/", "%", "=", "<", ">", "&", "|", "~", "(", ")", ",", ".", ";",
  ].map { Array($0.utf8) }

  private static func tokens(_ sql: String) -> [Token]? {
    let bytes = Array(sql.utf8)
    var out: [Token] = []
    var i = 0
    func isDigit(_ b: UInt8) -> Bool { b >= 48 && b <= 57 }
    func isWordStart(_ b: UInt8) -> Bool {
      (b >= 65 && b <= 90) || (b >= 97 && b <= 122) || b == 95 || b >= 128
    }
    func isWord(_ b: UInt8) -> Bool { isWordStart(b) || isDigit(b) || b == 36 }
    func add(_ kind: Kind, _ from: Int, _ to: Int) -> Bool {
      guard let text = String(bytes: bytes[from..<to], encoding: .utf8) else { return false }
      var key = ""
      var keyword = false
      if kind == .word {
        key = text.uppercased()
        keyword = text.withCString { sqlite3_keyword_check($0, Int32(to - from)) } != 0
      } else if kind == .symbol {
        key = text
      }
      out.append(Token(kind: kind, text: text, key: key, keyword: keyword))
      return true
    }
    while i < bytes.count {
      let b = bytes[i]
      let start = i
      if b == 32 || (b >= 9 && b <= 13) {
        while i < bytes.count, bytes[i] == 32 || (bytes[i] >= 9 && bytes[i] <= 13) { i += 1 }
        guard add(.trivia, start, i) else { return nil }
      } else if b == 45, i + 1 < bytes.count, bytes[i + 1] == 45 {
        while i < bytes.count, bytes[i] != 10 { i += 1 }
        // A line comment needs its line end, or the text after it would join the comment.
        guard i < bytes.count else { return nil }
        i += 1
        guard add(.trivia, start, i) else { return nil }
      } else if b == 47, i + 1 < bytes.count, bytes[i + 1] == 42 {
        i += 2
        while i + 1 < bytes.count, !(bytes[i] == 42 && bytes[i + 1] == 47) { i += 1 }
        guard i + 1 < bytes.count else { return nil }
        i += 2
        guard add(.trivia, start, i) else { return nil }
      } else if b == 39 || b == 34 || b == 96 {
        i += 1
        while true {
          guard i < bytes.count else { return nil }
          if bytes[i] == b {
            if i + 1 < bytes.count, bytes[i + 1] == b {
              i += 2
              continue
            }
            i += 1
            break
          }
          i += 1
        }
        guard add(b == 39 ? .string : .quoted, start, i) else { return nil }
      } else if b == 91 {
        while i < bytes.count, bytes[i] != 93 { i += 1 }
        guard i < bytes.count else { return nil }
        i += 1
        guard add(.quoted, start, i) else { return nil }
      } else if isDigit(b) || (b == 46 && i + 1 < bytes.count && isDigit(bytes[i + 1])) {
        let hex = b == 48 && i + 1 < bytes.count && (bytes[i + 1] == 120 || bytes[i + 1] == 88)
        i += 1
        while i < bytes.count {
          let c = bytes[i]
          if isDigit(c) || c == 46 || c == 95 || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) {
            i += 1
          } else if (c == 43 || c == 45), !hex, bytes[i - 1] == 101 || bytes[i - 1] == 69,
            i + 1 < bytes.count, isDigit(bytes[i + 1])
          {
            i += 1
          } else {
            break
          }
        }
        guard add(.number, start, i) else { return nil }
      } else if isWordStart(b) {
        while i < bytes.count, isWord(bytes[i]) { i += 1 }
        guard add(.word, start, i) else { return nil }
      } else if b == 63 || b == 58 || b == 64 || b == 36 {
        i += 1
        while i < bytes.count, isWord(bytes[i]) { i += 1 }
        guard b == 63 || i > start + 1 else { return nil }
        guard add(.parameter, start, i) else { return nil }
      } else if let symbol = symbols.first(where: {
        i + $0.count <= bytes.count && Array(bytes[i..<(i + $0.count)]) == $0
      }) {
        i += symbol.count
        guard add(.symbol, start, i) else { return nil }
      } else {
        return nil
      }
    }
    return out
  }

  // MARK: Reading operands

  /// Keywords that are values.
  private static let valueWords: Set<String> = [
    "NULL", "CURRENT_DATE", "CURRENT_TIME", "CURRENT_TIMESTAMP",
  ]
  /// Keywords that are also called as functions, or open a bracketed value.
  private static let calledWords: Set<String> = ["CAST", "REPLACE", "LIKE", "GLOB", "EXISTS", "IF"]
  /// What may come just before an arithmetic expression. None of these binds tighter than
  /// arithmetic, so the expression after one is whole.
  private static let leftWords: Set<String> = [
    "SELECT", "DISTINCT", "ALL", "WHERE", "AND", "OR", "NOT", "ON", "WHEN", "THEN", "ELSE", "CASE",
    "BY", "HAVING", "LIMIT", "OFFSET", "BETWEEN", "RETURNING", "IS",
  ]
  private static let leftSymbols: Set<String> = [
    "(", ",", "=", "==", "<", "<=", ">", ">=", "!=", "<>", "&", "|", "<<", ">>",
  ]
  /// What may not come just after one: these would belong to its last operand.
  private static let rightSymbols: Set<String> = ["(", ".", "||", "->", "->>", "+", "-", "*", "/", "%", "~"]
  private static let arithmetic: Set<String> = ["+", "-", "*", "/", "%"]

  private struct Reader {
    let all: [Token]
    /// Positions in `all` of the tokens that are not spaces or comments.
    let at: [Int]
    func token(_ i: Int) -> Token? { i >= 0 && i < at.count ? all[at[i]] : nil }
    func symbol(_ i: Int, _ text: String) -> Bool {
      guard let found = token(i) else { return false }
      return found.kind == .symbol && found.key == text
    }
    func word(_ i: Int, _ text: String) -> Bool {
      guard let found = token(i) else { return false }
      return found.kind == .word && found.key == text
    }
    /// The position after the bracket that closes the one at `i`.
    func closed(_ i: Int, _ limit: Int) -> Int? {
      var depth = 0
      var j = i
      while j < limit {
        if symbol(j, "(") {
          depth += 1
        } else if symbol(j, ")") {
          depth -= 1
          if depth == 0 { return j + 1 }
        }
        j += 1
      }
      return nil
    }
    /// The position after the END that closes the CASE at `i`.
    func ended(_ i: Int, _ limit: Int) -> Int? {
      var depth = 0
      var j = i
      while j < limit {
        if word(j, "CASE"), token(j)?.keyword == true {
          depth += 1
        } else if word(j, "END"), token(j)?.keyword == true {
          depth -= 1
          if depth == 0 { return j + 1 }
        }
        j += 1
      }
      return nil
    }
    /// One operand starting at `i`: its signs, the value, and what binds tighter than
    /// arithmetic after it. Returns the position after it, or nil when it cannot be read.
    func operand(_ start: Int, _ limit: Int) -> Int? {
      var i = start
      while i < limit, symbol(i, "-") || symbol(i, "+") || symbol(i, "~") { i += 1 }
      guard i < limit, let first = token(i) else { return nil }
      switch first.kind {
      case .number, .string, .parameter:
        i += 1
      case .symbol:
        guard first.key == "(", let end = closed(i, limit) else { return nil }
        i = end
      case .quoted, .word:
        if first.kind == .word, first.keyword {
          if ExactArithmetic.valueWords.contains(first.key) {
            i += 1
          } else if first.key == "CASE" {
            guard let end = ended(i, limit) else { return nil }
            i = end
          } else if ExactArithmetic.calledWords.contains(first.key), symbol(i + 1, "(") {
            guard let end = closed(i + 1, limit) else { return nil }
            i = end
          } else {
            return nil
          }
          break
        }
        i += 1
        var named = first.kind == .word
        while i + 1 < limit, symbol(i, "."), let next = token(i + 1),
          next.kind == .word || next.kind == .quoted
        {
          named = next.kind == .word
          i += 2
        }
        // `t.*` is not a value.
        if symbol(i, ".") { return nil }
        if named, i < limit, symbol(i, "(") {
          guard let end = closed(i, limit) else { return nil }
          i = end
          if word(i, "FILTER"), symbol(i + 1, "("), let end = closed(i + 1, limit) { i = end }
          if word(i, "OVER") {
            if symbol(i + 1, "("), let end = closed(i + 1, limit) {
              i = end
            } else if let name = token(i + 1), i + 1 < limit,
              name.kind == .quoted || (name.kind == .word && !name.keyword)
            {
              i += 2
            } else {
              return nil
            }
          }
        }
      case .trivia:
        return nil
      }
      // What binds tighter than arithmetic stays with the operand.
      while i < limit {
        if word(i, "COLLATE"), i + 1 < limit, let name = token(i + 1),
          name.kind == .word || name.kind == .quoted
        {
          i += 2
        } else if symbol(i, "||") || symbol(i, "->") || symbol(i, "->>") {
          guard let end = operand(i + 1, limit) else { return nil }
          i = end
        } else {
          break
        }
      }
      return i <= limit ? i : nil
    }
    func startsOperand(_ i: Int) -> Bool {
      guard let found = token(i) else { return false }
      switch found.kind {
      case .number, .string, .parameter, .quoted: return true
      case .symbol: return ["(", "-", "+", "~"].contains(found.key)
      case .word:
        return !found.keyword || ExactArithmetic.valueWords.contains(found.key)
          || found.key == "CASE" || ExactArithmetic.calledWords.contains(found.key)
      case .trivia: return false
      }
    }
    func safeLeft(_ i: Int) -> Bool {
      guard let before = token(i - 1) else { return false }
      switch before.kind {
      case .symbol: return ExactArithmetic.leftSymbols.contains(before.key)
      case .word: return before.keyword && ExactArithmetic.leftWords.contains(before.key)
      default: return false
      }
    }
    func safeRight(_ i: Int, _ limit: Int) -> Bool {
      guard i < limit, let after = token(i) else { return true }
      switch after.kind {
      case .symbol: return !ExactArithmetic.rightSymbols.contains(after.key)
      case .number, .parameter: return false
      default: return true
      }
    }
    /// The text of the tokens from `lo` up to `hi`, with the arithmetic inside rewritten.
    func emit(_ lo: Int, _ hi: Int, operand whole: Bool = false) -> String {
      var out = ""
      var i = lo
      func raw(_ i: Int) {
        out += all[at[i]].text
        // Spaces and comments after a token travel with it, inside the range.
        if i + 1 < hi {
          for index in (at[i] + 1)..<at[i + 1] { out += all[index].text }
        }
      }
      while i < hi {
        if !(whole && i == lo), startsOperand(i), safeLeft(i), let chain = chain(i, hi) {
          out += chain.text
          i = chain.end
          if i < hi {
            for index in (at[i - 1] + 1)..<at[i] { out += all[index].text }
          }
        } else {
          raw(i)
          i += 1
        }
      }
      return out
    }
    /// A run of operands joined by arithmetic, as nested calls, or nil when there is no such
    /// run here that can be read whole.
    func chain(_ start: Int, _ limit: Int) -> (text: String, end: Int)? {
      var operands: [(Int, Int)] = []
      var operators: [String] = []
      guard var i = operand(start, limit) else { return nil }
      operands.append((start, i))
      while i < limit, let next = token(i), next.kind == .symbol,
        ExactArithmetic.arithmetic.contains(next.key)
      {
        // An operand that cannot be read spoils the whole run, never part of it.
        guard let end = operand(i + 1, limit) else { return nil }
        operators.append(next.key)
        operands.append((i + 1, end))
        i = end
      }
      guard operators.contains(where: { $0 != "%" }), safeRight(i, limit) else { return nil }
      let texts = operands.map { emit($0.0, $0.1, operand: true) }
      // Multiplication, division and remainder first, then addition and subtraction, each
      // from the left, as SQLite reads them.
      var terms: [String] = []
      var joins: [String] = []
      var term = texts[0]
      for (index, sign) in operators.enumerated() {
        let right = texts[index + 1]
        switch sign {
        case "*": term = "sevra_mul(\(term), \(right))"
        case "/": term = "sevra_div(\(term), \(right))"
        case "%": term = "(\(term) % \(right))"
        default:
          terms.append(term)
          joins.append(sign)
          term = right
        }
      }
      terms.append(term)
      var text = terms[0]
      for (index, sign) in joins.enumerated() {
        text = (sign == "+" ? "sevra_add" : "sevra_sub") + "(\(text), \(terms[index + 1]))"
      }
      return (text, i)
    }
  }

  /// The statement with its arithmetic made exact, or nil when there is nothing to change or
  /// the statement is not one this reads.
  static func rewritten(_ sql: String) -> String? {
    guard sql.utf8.count <= 100_000, let all = tokens(sql) else { return nil }
    let at = all.indices.filter { all[$0].kind != .trivia }
    guard let first = at.first, all[first].kind == .word,
      ["SELECT", "WITH", "INSERT", "UPDATE", "DELETE", "VALUES", "REPLACE"].contains(all[first].key),
      at.contains(where: {
        all[$0].kind == .symbol && ["+", "-", "*", "/"].contains(all[$0].key)
      })
    else { return nil }
    let reader = Reader(all: all, at: at)
    var out = all[..<first].map(\.text).joined()
    out += reader.emit(0, at.count)
    if let last = at.last { out += all[(last + 1)...].map(\.text).joined() }
    return out == sql ? nil : out
  }

  // MARK: The functions

  private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

  private enum Number {
    case null
    case whole(Int64)
    case real(Double)
  }

  /// A value as SQLite's arithmetic reads it: text that is a number counts as that number,
  /// and other text counts by its leading digits, or as zero.
  private static func number(_ value: OpaquePointer?) -> Number {
    guard let value else { return .null }
    switch sqlite3_value_numeric_type(value) {
    case SQLITE_NULL: return .null
    case SQLITE_INTEGER: return .whole(sqlite3_value_int64(value))
    case SQLITE_FLOAT: return .real(sqlite3_value_double(value))
    default:
      let number = sqlite3_value_double(value)
      if number == number.rounded(), abs(number) < 9e15 { return .whole(Int64(number)) }
      return .real(number)
    }
  }

  private static func written(_ number: Double) -> Decimal? {
    guard number.isFinite, abs(number) < 1e15 else { return nil }
    return Decimal(string: String(format: "%.15g", number))
  }

  private static let powers: [Double] = (0...18).map { pow(10, Double($0)) }
  private static let wholePowers: [Int64] = (0...18).map { Int64(pow(10, Double($0))) }

  /// A number as a whole count of a decimal unit: 12.34 is 1234 hundredths. Found only when
  /// the number has at most nine decimals and fifteen digits, which is how it is written.
  private static func scaled(_ number: Double) -> (Int64, Int)? {
    for places in 0...9 {
      let shifted = number * powers[places]
      let whole = shifted.rounded()
      guard abs(whole) < 1e15 else { return nil }
      if abs(shifted - whole) <= abs(shifted) * 2.5e-16 { return (Int64(whole), places) }
    }
    return nil
  }

  /// The same result as the decimal path, from whole-number arithmetic, when both numbers
  /// are short enough for that to be exact. Most money and quantities are.
  private static func quick(_ sign: UInt8, _ x: Double, _ y: Double) -> Double? {
    guard let (m, j) = scaled(x), let (n, k) = scaled(y) else { return nil }
    let limit: Int64 = 9_007_199_254_740_992
    switch sign {
    case 43, 45:
      let places = max(j, k)
      let (a, overA) = m.multipliedReportingOverflow(by: wholePowers[places - j])
      let (b, overB) = n.multipliedReportingOverflow(by: wholePowers[places - k])
      guard !overA, !overB else { return nil }
      let (sum, over) = sign == 43 ? a.addingReportingOverflow(b) : a.subtractingReportingOverflow(b)
      guard !over, abs(sum) < limit else { return nil }
      return Double(sum) / powers[places]
    case 42:
      let (product, over) = m.multipliedReportingOverflow(by: n)
      guard !over, abs(product) < limit else { return nil }
      return Double(product) / powers[j + k]
    default:
      // (m / 10^j) / (n / 10^k) is (m * 10^k) / (n * 10^j), and dividing two whole numbers
      // that binary holds exactly gives the nearest number to the true quotient.
      let (top, overTop) = m.multipliedReportingOverflow(by: wholePowers[k])
      let (bottom, overBottom) = n.multipliedReportingOverflow(by: wholePowers[j])
      guard !overTop, !overBottom, abs(top) < limit, abs(bottom) < limit, bottom != 0 else {
        return nil
      }
      return Double(top) / Double(bottom)
    }
  }

  /// One operation on two values. Whole numbers follow SQLite exactly. With a fraction on
  /// either side the result is computed on the numbers as written.
  static func compute(_ sign: UInt8, _ context: OpaquePointer?, _ left: OpaquePointer?, _ right: OpaquePointer?) {
    let a = number(left)
    let b = number(right)
    var x = 0.0
    var y = 0.0
    switch (a, b) {
    case (.null, _), (_, .null):
      sqlite3_result_null(context)
      return
    case (.whole(let p), .whole(let q)):
      switch sign {
      case 43, 45, 42:
        let (value, over) =
          sign == 43
          ? p.addingReportingOverflow(q)
          : sign == 45 ? p.subtractingReportingOverflow(q) : p.multipliedReportingOverflow(by: q)
        if !over {
          sqlite3_result_int64(context, value)
          return
        }
      default:
        if q == 0 {
          sqlite3_result_null(context)
          return
        }
        if !(p == Int64.min && q == -1) {
          sqlite3_result_int64(context, p / q)
          return
        }
      }
      x = Double(p)
      y = Double(q)
    case (.whole(let p), .real(let q)):
      x = Double(p)
      y = q
    case (.real(let p), .whole(let q)):
      x = p
      y = Double(q)
    case (.real(let p), .real(let q)):
      x = p
      y = q
    }
    if sign == 47, y == 0 {
      sqlite3_result_null(context)
      return
    }
    let binary = sign == 43 ? x + y : sign == 45 ? x - y : sign == 42 ? x * y : x / y
    guard binary.isFinite else {
      if binary.isNaN { sqlite3_result_null(context) } else { sqlite3_result_double(context, binary) }
      return
    }
    // Whole values are exact in binary while they stay below 2^53, and a quotient of two of
    // them is already the nearest number to the true one.
    if x == x.rounded(), y == y.rounded(), abs(x) < 9e15, abs(y) < 9e15, abs(binary) < 9e15 {
      sqlite3_result_double(context, binary)
      return
    }
    if let quick = quick(sign, x, y) {
      sqlite3_result_double(context, quick)
      return
    }
    guard let p = written(x), let q = written(y) else {
      sqlite3_result_double(context, binary)
      return
    }
    let exact = sign == 43 ? p + q : sign == 45 ? p - q : sign == 42 ? p * q : p / q
    guard !exact.isNaN, let value = Double(NSDecimalNumber(decimal: exact).stringValue),
      value.isFinite
    else {
      sqlite3_result_double(context, binary)
      return
    }
    sqlite3_result_double(context, value)
  }

  static func install(_ handle: OpaquePointer?) -> Bool {
    for (name, sign) in [("sevra_add", 43), ("sevra_sub", 45), ("sevra_mul", 42), ("sevra_div", 47)] {
      guard
        sqlite3_create_function_v2(
          handle, name, 2, SQLITE_UTF8 | SQLITE_DETERMINISTIC | SQLITE_INNOCUOUS,
          UnsafeMutableRawPointer(bitPattern: sign),
          { context, _, values in
            let sign = UInt8(Int(bitPattern: sqlite3_user_data(context)))
            ExactArithmetic.compute(sign, context, values?[0], values?[1])
          }, nil, nil, nil) == SQLITE_OK
      else { return false }
    }
    return true
  }
}
