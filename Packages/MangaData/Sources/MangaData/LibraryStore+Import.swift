import CoreGraphics
import Foundation
import MangaCore

/// What an import did.
public struct ImportReport: Equatable, Sendable {
  /// The manga the files went to, new or existing.
  public var mangaID: UUID
  /// File names copied into the library.
  public var copied: [String]
  /// Files that were not copied, each with the reason.
  public var skipped: [String]
}

extension LibraryStore {
  /// Imports a folder as one manga. The folder name is the title. Its CBZ and
  /// PDF files become the volumes. Other files and sub-folders are skipped.
  ///
  /// Files that are still in iCloud are downloaded first, and this waits for
  /// them. `progress` reports `(ready, total)` while it waits.
  ///
  /// A manga with the same title (case-insensitive) already in the library
  /// receives the files: finished volumes keep their progress.
  public func importFolder(
    at folder: URL,
    progress: @Sendable (Int, Int) -> Void = { _, _ in }
  ) async throws -> ImportReport {
    // Hidden files are read too: iCloud shows a file that is not downloaded as a hidden placeholder.
    let children = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: [])
    let candidates = children.filter {
      ICloudDownloads.isPlaceholder($0) || (!$0.lastPathComponent.hasPrefix(".") && isRegularFile($0))
    }
    let files = try await ICloudDownloads.ensureReady(candidates, progress: progress)
    let title = folder.lastPathComponent
    let existing = mangas.first { $0.title.caseInsensitiveCompare(title) == .orderedSame }
    return try add(files: files, to: existing?.id, title: title)
  }

  /// Imports loose files. They go to `mangaID` when given, or to a new manga called `title`.
  /// Files still in iCloud are downloaded first; `progress` reports `(ready, total)`.
  public func importFiles(
    _ files: [URL],
    into mangaID: UUID?,
    title: String,
    progress: @Sendable (Int, Int) -> Void = { _, _ in }
  ) async throws -> ImportReport {
    let ready = try await ICloudDownloads.ensureReady(files, progress: progress)
    return try add(files: ready, to: mangaID, title: title)
  }

  /// Runs an import. If it fails half way, the library goes back to how it was.
  private func add(files: [URL], to existingID: UUID?, title: String) throws -> ImportReport {
    let before = mangas
    do {
      return try performAdd(files: files, to: existingID, title: title)
    } catch {
      mangas = before
      throw error
    }
  }

  private func performAdd(files: [URL], to existingID: UUID?, title: String) throws -> ImportReport {
    var skipped: [String] = []
    var candidates: [(source: URL, name: String, kind: VolumeKind, size: Int64)] = []
    var seen = Set<String>()
    for url in files {
      let name = url.lastPathComponent
      guard let kind = VolumeKind(fileName: name) else {
        skipped.append("\(name): not a CBZ or PDF file")
        continue
      }
      // Two files with the same name would share one volume; keep the first.
      guard seen.insert(name.lowercased()).inserted else {
        skipped.append("\(name): another file with this name is in the same import")
        continue
      }
      let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize).map(Int64.init) ?? 0
      candidates.append((url, name, kind, size))
    }
    guard !candidates.isEmpty else { throw MangaDataError.nothingToImport }

    let isNew = existingID == nil
    let mangaID = existingID ?? UUID()
    if isNew {
      mangas.append(Manga(id: mangaID, title: title))
    }
    guard let index = mangas.firstIndex(where: { $0.id == mangaID }) else {
      throw MangaDataError.nothingToImport
    }

    // What the manga held before, to put back a volume whose copy fails.
    let existed = Set(mangas[index].volumes.map { $0.fileName.lowercased() })
    let wasDownloaded = Set(mangas[index].downloadedVolumes.map { $0.fileName.lowercased() })

    mangas[index].merge(imported: candidates.map {
      Volume(fileName: $0.name, kind: $0.kind, byteSize: $0.size)
    })

    let folder = root.appending(path: mangaID.uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

    var copied: [String] = []
    for candidate in candidates {
      guard let volume = mangas[index].volumes.first(where: {
        $0.fileName.caseInsensitiveCompare(candidate.name) == .orderedSame
      }) else { continue }
      let destination = fileURL(mangaID: mangaID, volume: volume)
      let temporary = folder.appending(path: ".incoming-\(UUID().uuidString)")
      do {
        // Copy beside the final file, check it, and only then swap it in, so a
        // failed copy never destroys a good copy that was already there.
        try FileManager.default.copyItem(at: candidate.source, to: temporary)
        let pages = pageCount(of: temporary, kind: candidate.kind)
        guard pages > 0 else { throw MangaDataError.unreadable(candidate.name) }
        if FileManager.default.fileExists(atPath: destination.path) {
          _ = try FileManager.default.replaceItemAt(destination, withItemAt: temporary)
        } else {
          try FileManager.default.moveItem(at: temporary, to: destination)
        }
        mangas[index].setPageCount(pages, volumeID: volume.id)
        makeVolumeCover(mangaID: mangaID, volumeID: volume.id)
        copied.append(candidate.name)
      } catch {
        try? FileManager.default.removeItem(at: temporary)
        let key = candidate.name.lowercased()
        if !existed.contains(key) {
          mangas[index].removeVolume(volumeID: volume.id)
        } else if !wasDownloaded.contains(key) {
          mangas[index].removeFile(volumeID: volume.id)
        }
        skipped.append("\(candidate.name): \(error.localizedDescription)")
      }
    }

    if copied.isEmpty {
      // Nothing was copied: a new manga must not stay in the library empty.
      if isNew { try? FileManager.default.removeItem(at: folder) }
      throw MangaDataError.nothingToImport
    }

    makeCoverIfMissing(mangaID: mangaID)
    try save()
    return ImportReport(mangaID: mangaID, copied: copied, skipped: skipped)
  }

  /// Page count of a copied file, or `0` if it cannot be read.
  private func pageCount(of url: URL, kind: VolumeKind) -> Int {
    switch kind {
    case .cbz: (try? CBZReader.pagePaths(in: url).count) ?? 0
    case .pdf: PDFReader.pageCount(of: url)
    }
  }

  /// Writes the manga cover from the first readable page of the first downloaded volume.
  private func makeCoverIfMissing(mangaID: UUID) {
    let cover = coverURL(mangaID: mangaID)
    guard !FileManager.default.fileExists(atPath: cover.path),
      let manga = mangas.first(where: { $0.id == mangaID }),
      let volume = manga.downloadedVolumes.first
    else { return }
    if let image = firstPage(of: volume, mangaID: mangaID) {
      try? CoverImage.writeJPEG(image, to: cover)
    }
  }

  /// The first readable page of a volume, scaled for a cover.
  func firstPage(of volume: Volume, mangaID: UUID) -> CGImage? {
    let file = fileURL(mangaID: mangaID, volume: volume)
    switch volume.kind {
    case .cbz:
      return (try? CBZReader.pagePaths(in: file).first).flatMap { path in
        (try? CBZReader.pageData(at: path, in: file)).flatMap { CoverImage.decode($0) }
      }
    case .pdf:
      return try? PDFReader.renderPage(at: 0, of: file, maxSide: 600)
    }
  }

  private func isRegularFile(_ url: URL) -> Bool {
    (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
  }
}
