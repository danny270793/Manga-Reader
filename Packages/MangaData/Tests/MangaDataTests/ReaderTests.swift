import CoreGraphics
import Foundation
import Testing

@testable import MangaData

@Suite("CBZ and PDF readers")
struct ReaderTests {
  @Test("pages come back in reading order, without the extra files")
  func cbzPageOrder() throws {
    let dir = try Fixtures.temporaryDirectory()
    let cbz = dir.appending(path: "tomo.cbz")
    try Fixtures.makeCBZ(
      at: cbz,
      pages: ["10.jpg", "2.jpg", "1.jpg", "03.png"],
      extra: ["ComicInfo.xml", "__MACOSX/._1.jpg", ".hidden.jpg"])

    let paths = try CBZReader.pagePaths(in: cbz)

    #expect(paths == ["1.jpg", "2.jpg", "03.png", "10.jpg"])
  }

  @Test("a page can be read back as image data")
  func cbzPageData() throws {
    let dir = try Fixtures.temporaryDirectory()
    let cbz = dir.appending(path: "tomo.cbz")
    try Fixtures.makeCBZ(at: cbz, pages: ["1.jpg"])

    let data = try CBZReader.pageData(at: "1.jpg", in: cbz)

    // JPEG files start with FF D8.
    #expect(Array(data.prefix(2)) == [0xFF, 0xD8])
  }

  @Test("an archive without images is rejected")
  func cbzWithoutImages() throws {
    let dir = try Fixtures.temporaryDirectory()
    let cbz = dir.appending(path: "empty.cbz")
    try Fixtures.makeCBZ(at: cbz, pages: [], extra: ["ComicInfo.xml"])

    #expect(throws: MangaDataError.noPages("empty.cbz")) {
      try CBZReader.pagePaths(in: cbz)
    }
  }

  @Test("a file that is not a zip is unreadable")
  func garbageCBZ() throws {
    let dir = try Fixtures.temporaryDirectory()
    let file = dir.appending(path: "broken.cbz")
    try Data("hello".utf8).write(to: file)

    #expect(throws: MangaDataError.unreadable("broken.cbz")) {
      try CBZReader.pagePaths(in: file)
    }
  }

  @Test("a PDF reports its pages and renders one of them")
  func pdf() throws {
    let dir = try Fixtures.temporaryDirectory()
    let pdf = dir.appending(path: "tomo.pdf")
    Fixtures.makePDF(at: pdf, pages: 3)

    #expect(PDFReader.pageCount(of: pdf) == 3)
    let image = try PDFReader.renderPage(at: 1, of: pdf, maxSide: 300)
    #expect(max(image.width, image.height) == 300)
  }
}
