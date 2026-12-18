/// Orders file names the way people read them: "tomo 2" before "tomo 10".
///
/// A name is split into runs of digits and runs of everything else. Digit runs
/// compare by their numeric value, text runs compare case-insensitively.
public enum NaturalSort {
  /// `true` when `lhs` comes before `rhs`.
  public static func isOrderedBefore(_ lhs: String, _ rhs: String) -> Bool {
    let a = chunks(of: lhs)
    let b = chunks(of: rhs)
    for (x, y) in zip(a, b) {
      switch (x, y) {
      case (.number(let m), .number(let n)):
        if m != n { return isSmaller(m, than: n) }
      case (.text(let s), .text(let t)):
        if s != t { return s < t }
      case (.number, .text):
        return true
      case (.text, .number):
        return false
      }
    }
    if a.count != b.count { return a.count < b.count }
    // Same letters and numbers: fall back to the raw text, so the order is stable.
    return lhs < rhs
  }

  private enum Chunk {
    /// Digits with leading zeros removed. "007" is stored as "7".
    case number(String)
    /// Lower-cased text.
    case text(String)
  }

  /// Compares two numbers without leading zeros: a longer one is bigger.
  private static func isSmaller(_ m: String, than n: String) -> Bool {
    if m.count != n.count { return m.count < n.count }
    return m < n
  }

  private static func chunks(of name: String) -> [Chunk] {
    var result: [Chunk] = []
    var current = ""
    var currentIsDigit: Bool?

    func flush() {
      guard let isDigit = currentIsDigit, !current.isEmpty else { return }
      if isDigit {
        let trimmed = current.drop(while: { $0 == "0" })
        result.append(.number(trimmed.isEmpty ? "0" : String(trimmed)))
      } else {
        result.append(.text(current.lowercased()))
      }
      current = ""
    }

    for character in name {
      let isDigit = character.isASCII && character.isNumber
      if isDigit != currentIsDigit {
        flush()
        currentIsDigit = isDigit
      }
      current.append(character)
    }
    flush()
    return result
  }
}
