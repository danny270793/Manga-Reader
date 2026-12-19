import Foundation
import MangaCore
import MangaData
import Observation

/// The library as the screens see it. The files are handled by `LibraryStore`;
/// this model keeps the list and reports what each import did.
@MainActor @Observable
final class LibraryModel {
  private(set) var mangas: [Manga] = []
  private(set) var store: LibraryStore?
  /// The last message to show: an import summary or an error.
  var message: String?
  /// Loose files waiting for the user to name their manga.
  var pendingFiles: [URL] = []
  var pendingTitle = ""

  func load() async {
    guard store == nil else { return }
    do {
      let store = try LibraryStore(root: try LibraryStore.defaultRoot())
      self.store = store
      mangas = await store.mangas
    } catch {
      message = error.localizedDescription
    }
  }

  /// Reloads the list from the store, such as after reading changed the progress.
  func refresh() async {
    guard let store else { return }
    mangas = await store.mangas
  }

  /// The preview of one volume. The file may not exist yet; the view shows a placeholder then.
  func volumeCoverURL(mangaID: UUID, volumeID: UUID) -> URL? {
    store?.volumeCoverURL(mangaID: mangaID, volumeID: volumeID)
  }

  /// Makes the previews that older imports do not have yet.
  func ensureVolumeCovers(mangaID: UUID) async {
    await store?.makeVolumeCovers(mangaID: mangaID)
  }

  func manga(id: UUID) -> Manga? {
    mangas.first { $0.id == id }
  }

  /// The cover image of a manga, or `nil` before the store is open.
  func coverURL(for mangaID: UUID) -> URL? {
    store?.coverURL(mangaID: mangaID)
  }

  /// Imports a folder. Its name is the manga title.
  func importFolder(_ folder: URL) async {
    await perform([folder]) { store in
      try await store.importFolder(at: folder)
    }
  }

  /// Puts loose files into the manga called `title`, or into a new one.
  func importFiles(_ files: [URL], title: String) async {
    // An empty name would make a manga with no title: use the first file's name.
    let name = title.isEmpty ? (files.first?.deletingPathExtension().lastPathComponent ?? "") : title
    let existing = mangas.first { $0.title.caseInsensitiveCompare(name) == .orderedSame }?.id
    await perform(files) { store in
      try await store.importFiles(files, into: existing, title: name)
    }
  }

  /// Puts files back into a manga whose copies were removed.
  func reimport(_ files: [URL], mangaID: UUID) async {
    await perform(files) { store in
      try await store.importFiles(files, into: mangaID, title: "")
    }
  }

  /// Runs an import, keeping the security-scoped access the Files app gave us.
  private func perform(
    _ urls: [URL],
    _ work: (LibraryStore) async throws -> ImportReport
  ) async {
    guard let store else { return }
    let scoped = urls.filter { $0.startAccessingSecurityScopedResource() }
    defer { scoped.forEach { $0.stopAccessingSecurityScopedResource() } }
    do {
      let report = try await work(store)
      mangas = await store.mangas
      message = L("importSummary", report.copied.count, report.skipped.count)
    } catch {
      mangas = await store.mangas
      message = error.localizedDescription
    }
  }

  /// Space used by one manga, measured on disk.
  func storageUsage(for mangaID: UUID) async -> StorageUsage {
    guard let store else { return .empty }
    return await store.storageUsage(mangaID: mangaID)
  }

  /// Space used by every manga, measured on disk.
  func storageUsage() async -> [UUID: StorageUsage] {
    guard let store else { return [:] }
    var usage: [UUID: StorageUsage] = [:]
    for manga in mangas {
      usage[manga.id] = await store.storageUsage(mangaID: manga.id)
    }
    return usage
  }

  /// Deletes the copy of one volume, or of every volume of a manga. Progress stays.
  func removeFiles(mangaID: UUID, volumeID: UUID? = nil) async {
    guard let store else { return }
    do {
      try await store.removeFiles(mangaID: mangaID, volumeID: volumeID)
      mangas = await store.mangas
    } catch {
      message = error.localizedDescription
    }
  }

  /// Deletes a manga with everything in it.
  func deleteManga(id: UUID) async {
    guard let store else { return }
    do {
      try await store.deleteManga(id: id)
      mangas = await store.mangas
    } catch {
      message = error.localizedDescription
    }
  }
}
