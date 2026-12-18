import Foundation
import MangaCore

/// The library on the device.
///
/// Layout under `root`:
/// - `library.json`: every manga and its volumes (metadata and progress).
/// - `<mangaID>/<volumeID>.<cbz|pdf>`: the copied files.
/// - `<mangaID>/cover.jpg`: the cover shown in the library.
///
/// The folder is excluded from iCloud backup, so the copies are not uploaded.
public actor LibraryStore {
  public static let libraryFileName = "library.json"

  public let root: URL
  /// Every manga, in the order it was first imported.
  public internal(set) var mangas: [Manga]

  public init(root: URL) throws {
    self.root = root
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    var folder = root
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? folder.setResourceValues(values)
    mangas = try Self.load(from: root.appending(path: Self.libraryFileName))
  }

  /// The default location: Application Support/MangaReader.
  public static func defaultRoot() throws -> URL {
    let support = try FileManager.default.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    return support.appending(path: "MangaReader", directoryHint: .isDirectory)
  }

  public func manga(id: UUID) -> Manga? {
    mangas.first { $0.id == id }
  }

  /// Where the copy of a volume is stored.
  public nonisolated func fileURL(mangaID: UUID, volume: Volume) -> URL {
    root
      .appending(path: mangaID.uuidString, directoryHint: .isDirectory)
      .appending(path: "\(volume.id.uuidString).\(volume.kind.rawValue)")
  }

  public nonisolated func coverURL(mangaID: UUID) -> URL {
    root
      .appending(path: mangaID.uuidString, directoryHint: .isDirectory)
      .appending(path: "cover.jpg")
  }

  /// Deletes the copy of one volume, or of all the volumes of a manga.
  /// The metadata and the progress stay, so the volume still shows in the library.
  public func removeFiles(mangaID: UUID, volumeID: UUID? = nil) throws {
    guard let index = mangas.firstIndex(where: { $0.id == mangaID }) else { return }
    let targets = mangas[index].volumes.filter { volumeID == nil || $0.id == volumeID }
    for volume in targets where volume.isDownloaded {
      try? FileManager.default.removeItem(at: fileURL(mangaID: mangaID, volume: volume))
    }
    if let volumeID {
      mangas[index].removeFile(volumeID: volumeID)
    } else {
      mangas[index].removeAllFiles()
    }
    try save()
  }

  /// Deletes a manga with everything it holds: metadata, progress, files and cover.
  public func deleteManga(id: UUID) throws {
    mangas.removeAll { $0.id == id }
    let folder = root.appending(path: id.uuidString, directoryHint: .isDirectory)
    try? FileManager.default.removeItem(at: folder)
    try save()
  }

  /// Saves the last page opened of a volume.
  public func setLastPage(_ page: Int, mangaID: UUID, volumeID: UUID) throws {
    guard let index = mangas.firstIndex(where: { $0.id == mangaID }) else { return }
    mangas[index].setLastPage(page, volumeID: volumeID)
    try save()
  }

  /// Saves how many pages a volume has.
  public func setPageCount(_ count: Int, mangaID: UUID, volumeID: UUID) throws {
    guard let index = mangas.firstIndex(where: { $0.id == mangaID }) else { return }
    mangas[index].setPageCount(count, volumeID: volumeID)
    try save()
  }

  /// Writes `library.json` atomically.
  public func save() throws {
    let data = try JSONEncoder().encode(mangas)
    try data.write(to: root.appending(path: Self.libraryFileName), options: .atomic)
  }

  private static func load(from url: URL) throws -> [Manga] {
    guard FileManager.default.fileExists(atPath: url.path) else { return [] }
    return try JSONDecoder().decode([Manga].self, from: Data(contentsOf: url))
  }
}
