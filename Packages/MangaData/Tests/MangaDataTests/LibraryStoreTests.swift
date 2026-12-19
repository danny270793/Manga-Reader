import Foundation
import MangaCore
import Testing

@testable import MangaData

@Suite("LibraryStore")
struct LibraryStoreTests {
  /// A folder "Naruto" with two CBZ, one PDF and a text file that must be skipped.
  private func narutoFolder(in dir: URL) throws -> URL {
    try Fixtures.makeFolder(named: "Naruto", in: dir, files: [
      "tomo 10.cbz": { try Fixtures.makeCBZ(at: $0, pages: ["1.jpg", "2.jpg"]) },
      "tomo 2.cbz": { try Fixtures.makeCBZ(at: $0, pages: ["1.jpg", "2.jpg", "3.jpg"]) },
      "tomo 3.pdf": { Fixtures.makePDF(at: $0, pages: 4) },
      "notes.txt": { try Data("hi".utf8).write(to: $0) },
    ])
  }

  @Test("a folder becomes a manga with its volumes in reading order")
  func importFolder() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))

    let report = try await store.importFolder(at: try narutoFolder(in: dir))

    #expect(Set(report.copied) == ["tomo 2.cbz", "tomo 10.cbz", "tomo 3.pdf"])
    #expect(report.skipped.count == 1)
    let manga = try #require(await store.manga(id: report.mangaID))
    #expect(manga.title == "Naruto")
    #expect(manga.volumes.map(\.fileName) == ["tomo 2.cbz", "tomo 3.pdf", "tomo 10.cbz"])
    #expect(manga.volumes.map(\.pageCount) == [3, 4, 2])
    #expect(manga.downloadedVolumes.count == 3)
  }

  @Test("the copies and the cover are written to the library folder")
  func filesOnDisk() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))
    let report = try await store.importFolder(at: try narutoFolder(in: dir))
    let manga = try #require(await store.manga(id: report.mangaID))

    for volume in manga.volumes {
      let file = store.fileURL(mangaID: manga.id, volume: volume)
      #expect(FileManager.default.fileExists(atPath: file.path))
    }
    let cover = store.coverURL(mangaID: manga.id)
    #expect(FileManager.default.fileExists(atPath: cover.path))
  }

  @Test("the library survives a restart")
  func persists() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let root = dir.appending(path: "library")
    let first = try LibraryStore(root: root)
    let report = try await first.importFolder(at: try narutoFolder(in: dir))

    let second = try LibraryStore(root: root)

    let ids = await second.mangas.map(\.id)
    #expect(ids == [report.mangaID])
  }

  @Test("importing the same folder again keeps the progress and the ids")
  func reimportKeepsProgress() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))
    let folder = try narutoFolder(in: dir)
    let first = try await store.importFolder(at: folder)
    let before = try #require(await store.manga(id: first.mangaID))
    let tomo2 = try #require(before.volumes.first { $0.fileName == "tomo 2.cbz" })
    try await store.setLastPage(2, mangaID: first.mangaID, volumeID: tomo2.id)
    try await store.removeFiles(mangaID: first.mangaID, volumeID: tomo2.id)

    let second = try await store.importFolder(at: folder)

    #expect(second.mangaID == first.mangaID)
    let after = try #require(await store.manga(id: first.mangaID))
    #expect(after.volumes.count == 3)
    let kept = try #require(after.volume(id: tomo2.id))
    #expect(kept.lastPage == 2)
    #expect(kept.isDownloaded)
  }

  @Test("removing files keeps the manga, its progress and its page counts")
  func removeFilesKeepsMetadata() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))
    let report = try await store.importFolder(at: try narutoFolder(in: dir))
    let manga = try #require(await store.manga(id: report.mangaID))
    let volume = manga.volumes[0]
    let file = store.fileURL(mangaID: manga.id, volume: volume)

    try await store.removeFiles(mangaID: manga.id)

    #expect(!FileManager.default.fileExists(atPath: file.path))
    let after = try #require(await store.manga(id: manga.id))
    #expect(after.volumes.count == 3)
    #expect(after.downloadedVolumes.isEmpty)
    #expect(after.volumes[0].pageCount == volume.pageCount)
  }

  @Test("deleting a manga removes everything")
  func deleteManga() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let root = dir.appending(path: "library")
    let store = try LibraryStore(root: root)
    let report = try await store.importFolder(at: try narutoFolder(in: dir))

    try await store.deleteManga(id: report.mangaID)

    let remaining = await store.mangas
    #expect(remaining.isEmpty)
    #expect(!FileManager.default.fileExists(atPath: root.appending(path: report.mangaID.uuidString).path))
    let reopened = try LibraryStore(root: root)
    let persisted = await reopened.mangas
    #expect(persisted.isEmpty)
  }

  @Test("loose files that are not CBZ or PDF create nothing")
  func nothingSupported() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))
    let text = dir.appending(path: "notes.txt")
    try Data("hi".utf8).write(to: text)

    await #expect(throws: MangaDataError.nothingToImport) {
      _ = try await store.importFiles([text], into: nil, title: "Loose")
    }
    let mangas = await store.mangas
    #expect(mangas.isEmpty)
  }

  @Test("storage usage measures the files on disk and drops removed ones")
  func storageUsage() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let store = try LibraryStore(root: dir.appending(path: "library"))
    let report = try await store.importFolder(at: try narutoFolder(in: dir))
    let manga = try #require(await store.manga(id: report.mangaID))

    let full = await store.storageUsage(mangaID: manga.id)
    #expect(full.volumes.count == 3)
    #expect(full.total >= full.volumes.values.reduce(0, +))
    #expect(full.volumes[manga.volumes[0].id] == manga.volumes[0].byteSize)

    try await store.removeFiles(mangaID: manga.id, volumeID: manga.volumes[0].id)
    let after = await store.storageUsage(mangaID: manga.id)
    #expect(after.volumes[manga.volumes[0].id] == nil)
    #expect(after.volumes.count == 2)
    #expect(after.total < full.total)
  }
}
