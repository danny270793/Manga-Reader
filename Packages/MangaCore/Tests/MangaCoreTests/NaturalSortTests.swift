import Testing

@testable import MangaCore

@Suite("NaturalSort")
struct NaturalSortTests {
  @Test("numbers compare by value, not by text")
  func numbersByValue() {
    #expect(NaturalSort.isOrderedBefore("tomo 2.cbz", "tomo 10.cbz"))
    #expect(!NaturalSort.isOrderedBefore("tomo 10.cbz", "tomo 2.cbz"))
  }

  @Test("leading zeros do not change the value")
  func leadingZeros() {
    #expect(NaturalSort.isOrderedBefore("tomo 007.cbz", "tomo 10.cbz"))
    #expect(NaturalSort.isOrderedBefore("tomo 7.cbz", "tomo 08.cbz"))
  }

  @Test("text compares case-insensitively")
  func caseInsensitive() {
    #expect(NaturalSort.isOrderedBefore("akira", "Berserk"))
    #expect(!NaturalSort.isOrderedBefore("Berserk", "akira"))
  }

  @Test("a name with fewer chunks sorts first when the prefix matches")
  func prefix() {
    #expect(NaturalSort.isOrderedBefore("tomo", "tomo 1"))
  }

  @Test("sorting a list gives reading order")
  func sortsList() {
    let names = ["tomo 10.cbz", "tomo 2.cbz", "tomo 1.cbz", "Extra.pdf", "tomo 3.cbz"]
    let sorted = names.sorted(by: NaturalSort.isOrderedBefore)
    #expect(sorted == ["Extra.pdf", "tomo 1.cbz", "tomo 2.cbz", "tomo 3.cbz", "tomo 10.cbz"])
  }
}
