import CoreGraphics
import Foundation
import ZIPFoundation

@testable import MangaData

/// Test files are built on the fly in a temporary folder, so no manga is committed.
enum Fixtures {
  static func temporaryDirectory() throws -> URL {
    let url = FileManager.default.temporaryDirectory
      .appending(path: "MangaDataTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
  }

  /// A small JPEG page, written to `url`.
  static func writePage(at url: URL) throws {
    let context = CGContext(
      data: nil, width: 40, height: 60, bitsPerComponent: 8, bytesPerRow: 0,
      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(CGColor(red: 0.8, green: 0.2, blue: 0.2, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 40, height: 60))
    try CoverImage.writeJPEG(context.makeImage()!, to: url)
  }

  /// A CBZ with one page image per name in `pages`, plus any `extra` entries.
  static func makeCBZ(at url: URL, pages: [String], extra: [String] = []) throws {
    let archive = try Archive(url: url, accessMode: .create)
    let scratch = try temporaryDirectory()
    for name in pages {
      let file = scratch.appending(path: "page.jpg")
      try writePage(at: file)
      try archive.addEntry(with: name, fileURL: file)
    }
    for name in extra {
      let file = scratch.appending(path: "extra.txt")
      try Data("not a page".utf8).write(to: file)
      try archive.addEntry(with: name, fileURL: file)
    }
  }

  /// A PDF with `pages` blank pages.
  static func makePDF(at url: URL, pages: Int) {
    var box = CGRect(x: 0, y: 0, width: 300, height: 400)
    let context = CGContext(url as CFURL, mediaBox: &box, nil)!
    for _ in 0..<pages {
      context.beginPDFPage(nil)
      context.setFillColor(CGColor(red: 0.1, green: 0.5, blue: 0.9, alpha: 1))
      context.fill(CGRect(x: 20, y: 20, width: 260, height: 360))
      context.endPDFPage()
    }
    context.closePDF()
  }

  /// A folder named `title` with the given files inside it.
  static func makeFolder(named title: String, in parent: URL, files: [String: (URL) throws -> Void]) throws -> URL {
    let folder = parent.appending(path: title, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (name, write) in files {
      try write(folder.appending(path: name))
    }
    return folder
  }
}
