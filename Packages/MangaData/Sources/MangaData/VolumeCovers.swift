import CoreGraphics
import Foundation
import MangaCore

extension LibraryStore {
  /// Where the preview of one volume is stored: `<mangaID>/volumes/<volumeID>.jpg`.
  /// It is small (about 600 px) and stays when the volume's file is removed,
  /// so the volume still shows its cover.
  public nonisolated func volumeCoverURL(mangaID: UUID, volumeID: UUID) -> URL {
    root
      .appending(path: mangaID.uuidString, directoryHint: .isDirectory)
      .appending(path: "volumes", directoryHint: .isDirectory)
      .appending(path: "\(volumeID.uuidString).jpg")
  }

  /// Writes the preview of one volume, if it is not there yet and its file is on the device.
  func makeVolumeCover(mangaID: UUID, volumeID: UUID) {
    let target = volumeCoverURL(mangaID: mangaID, volumeID: volumeID)
    guard !FileManager.default.fileExists(atPath: target.path),
      let manga = mangas.first(where: { $0.id == mangaID }),
      let volume = manga.volume(id: volumeID), volume.isDownloaded,
      let image = firstPage(of: volume, mangaID: mangaID)
    else { return }
    do {
      try FileManager.default.createDirectory(
        at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
      try CoverImage.writeJPEG(image, to: target)
    } catch {
      // A missing preview only shows a placeholder; it must not fail the import.
    }
  }

  /// Makes the missing previews of every downloaded volume of a manga.
  /// Older imports did not have them, so this is run when the manga opens.
  public func makeVolumeCovers(mangaID: UUID) {
    guard let manga = mangas.first(where: { $0.id == mangaID }) else { return }
    for volume in manga.downloadedVolumes {
      makeVolumeCover(mangaID: mangaID, volumeID: volume.id)
    }
  }
}
