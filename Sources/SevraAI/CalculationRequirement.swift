import Foundation

/// A narrow backstop for quantitative comparison language, not a semantic proof
/// of arbitrary prose. The ordinary word "difference" also describes concepts
/// and interface controls; it must not by itself demand a dummy calculation.
package enum CalculationRequirement {
  package static func hasComparisonClaim(_ text: String) -> Bool {
    let numericDifference =
      #"\bdifferences?\b[^.!?\n]{0,80}?(?:\b(?:is|are|of|equals?)\b[ \t]*|[:=][ \t]*)[−+\-]?(?:\d|\.\d)"#
    let comparison = #"\bcheaper\b|\bmore expensive\b|\blower cost\b|\bhigher cost\b"#
    // A question or an offer names a comparison without claiming one: "you could ask which
    // supplier is cheaper" (November 28, 2026, a greeting refused for it). Each sentence is
    // read alone; one that asks, or names the comparison after which, whether or if, claims
    // nothing.
    let offered = try! NSRegularExpression(
      pattern: #"(?i)\b(?:which|whether|if)\b[^.!?\n]{0,60}?(?:"# + comparison + ")")
    let claim = try! NSRegularExpression(pattern: "(?i)" + comparison + "|" + numericDifference)
    // A sentence ends at . ! or ? before a space or the end, or at a line break, so a decimal
    // such as .25 stays in its sentence.
    let ends = try! NSRegularExpression(pattern: #"[.!?]+(?=\s|$)|\n"#)
    let units = text as NSString
    var start = 0
    var sentences: [(String, Bool)] = []
    for end in ends.matches(in: text, range: NSRange(location: 0, length: units.length)) {
      let mark = units.substring(with: end.range)
      sentences.append((units.substring(with: NSRange(location: start, length: end.range.location - start)), mark.contains("?")))
      start = end.range.location + end.range.length
    }
    sentences.append((units.substring(from: start), false))
    for (sentence, asked) in sentences where !asked {
      let whole = NSRange(sentence.startIndex..., in: sentence)
      guard claim.firstMatch(in: sentence, range: whole) != nil else { continue }
      // Drop each offered comparison, then look for a claim in what is left.
      let rest = offered.stringByReplacingMatches(in: sentence, range: whole, withTemplate: " ")
      if claim.firstMatch(in: rest, range: NSRange(rest.startIndex..., in: rest)) != nil {
        return true
      }
    }
    return false
  }
}
