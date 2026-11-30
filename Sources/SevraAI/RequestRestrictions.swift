import Foundation

/// Recognizes a narrow, explicit instruction in the current submission, never
/// retrieved text or a digest. This is an additional denial rule, not a general
/// intent classifier or a grant of permission when no phrase matches.
package enum RequestRestrictions {
  package static func isExplicitlyReadOnly(_ prompt: String) -> Bool {
    let phrases: Set<String> = [
      "make no changes", "do not change anything", "do not change the workbook",
      "do not make any changes", "don't make any changes", "do not make changes",
      "don't make changes",
      "do not save anything", "don't save anything", "ask before saving anything",
      "do not change or save anything", "don't change or save anything",
      "ask me before saving anything", "ask what you need before saving anything",
      "explain only", "explain without changing anything", "explain without making changes",
      "leave this workbook unchanged", "leave the workbook unchanged",
      "don't change anything", "don't change the workbook", "no changes",
      "no hagas cambios", "no cambies nada", "sin hacer cambios",
    ]
    // The restriction is often a clause of the question: "What would it be? Please don't
    // change anything." or "..., but don't change anything yet."
    let more: Set<String> = [
      "without changing anything", "without making changes", "without making any changes",
      "do not change the table", "don't change the table", "do not change any data",
      "don't change any data", "change nothing",
    ]
    func trimmed(_ clause: String) -> String {
      var words = clause.split(whereSeparator: \.isWhitespace).map(String.init)
      while let first = words.first, ["please", "but", "and", "also", "just"].contains(first) {
        words.removeFirst()
      }
      while let last = words.last, ["please", "yet", "now", "though"].contains(last) {
        words.removeLast()
      }
      return words.joined(separator: " ")
    }
    let sentences = prompt.lowercased().replacingOccurrences(of: "’", with: "'")
      .components(separatedBy: CharacterSet(charactersIn: ".!?;\n"))
      .map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
      .filter { !$0.isEmpty }
    return sentences.enumerated().contains { index, sentence in
      if sentence.hasPrefix("explain only ") { return true }
      return sentence.components(separatedBy: ",").map(trimmed).contains { clause in
        // "No changes." reports a finding as often as it gives an instruction, so it counts
        // only as the request's first or last sentence.
        if clause == "no changes" { return index == 0 || index == sentences.count - 1 }
        return phrases.contains(clause) || more.contains(clause)
      }
    }
  }
}
