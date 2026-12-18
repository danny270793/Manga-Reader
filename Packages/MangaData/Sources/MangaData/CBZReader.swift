import Foundation
import MangaCore
import ZIPFoundation

/// Reads a CBZ file: a zip archive that holds one image per page.
public enum CBZReader {
  /// Image extensions the app can decode with ImageIO.
  public static let imageExtensions: Set<String> = ["jpg", "jpeg", "png", "webp", "gif"]

  /// Paths of the page images, in reading order.
  ///
  /// Anything that is not an image is skipped: `ComicInfo.xml`, folders,
  /// hidden files and the `__MACOSX` folder that macOS adds when it zips.
  public static func pagePaths(in url: URL) throws -> [String] {
    let archive = try open(url)
    var paths: [String] = []
    for entry in archive where entry.type == .file {
      let parts = entry.path.split(separator: "/")
      if parts.contains("__MACOSX") { continue }
      guard let name = parts.last, !name.hasPrefix(".") else { continue }
      guard imageExtensions.contains((String(name) as NSString).pathExtension.lowercased()) else { continue }
      paths.append(entry.path)
    }
    guard !paths.isEmpty else { throw MangaDataError.noPages(url.lastPathComponent) }
    return paths.sorted(by: NaturalSort.isOrderedBefore)
  }

  /// The bytes of one page image.
  public static func pageData(at path: String, in url: URL) throws -> Data {
    let archive = try open(url)
    guard let entry = archive[path] else { throw MangaDataError.missingPage(path) }
    var data = Data()
    _ = try archive.extract(entry) { data.append($0) }
    return data
  }

  private static func open(_ url: URL) throws -> Archive {
    do {
      return try Archive(url: url, accessMode: .read)
    } catch {
      throw MangaDataError.unreadable(url.lastPathComponent)
    }
  }
}
