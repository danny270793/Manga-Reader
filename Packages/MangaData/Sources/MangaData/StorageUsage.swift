import Foundation

/// The space one manga takes on the device, measured on disk.
public struct StorageUsage: Equatable, Sendable {
  /// Everything in the manga's folder: the copies and the cover.
  public var total: Int64
  /// The size of each volume's copy, by volume id. Removed volumes are absent.
  public var volumes: [UUID: Int64]

  public static let empty = StorageUsage(total: 0, volumes: [:])
}

extension LibraryStore {
  /// Measures what one manga uses on disk. Reads the file sizes, so it reflects
  /// the real files, not the sizes saved at import.
  public func storageUsage(mangaID: UUID) -> StorageUsage {
    guard let manga = mangas.first(where: { $0.id == mangaID }) else { return .empty }
    var volumes: [UUID: Int64] = [:]
    for volume in manga.downloadedVolumes {
      let size = fileSize(at: fileURL(mangaID: mangaID, volume: volume))
      if size > 0 { volumes[volume.id] = size }
    }
    let folder = root.appending(path: mangaID.uuidString, directoryHint: .isDirectory)
    return StorageUsage(total: folderSize(at: folder), volumes: volumes)
  }

  private func fileSize(at url: URL) -> Int64 {
    Int64((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
  }

  /// Sum of the regular files under `folder`, or `0` if it does not exist.
  private func folderSize(at folder: URL) -> Int64 {
    guard
      let enumerator = FileManager.default.enumerator(
        at: folder, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey])
    else { return 0 }
    var total: Int64 = 0
    for case let url as URL in enumerator {
      guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
      total += fileSize(at: url)
    }
    return total
  }
}
