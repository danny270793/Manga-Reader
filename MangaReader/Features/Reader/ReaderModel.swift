import Foundation
import MangaCore
import MangaData
import Observation
import UIKit

/// Opens one volume for reading: counts its pages, decodes them one at a time,
/// and saves the page the reader is on.
@MainActor @Observable
final class ReaderModel {
  private(set) var pageCount = 0
  private(set) var currentPage: Int
  private(set) var failed = false

  let mangaID: UUID
  let volumeID: UUID
  private let store: LibraryStore
  private let file: URL
  private let kind: VolumeKind
  private let startPage: Int
  /// The last save. Each save waits for the one before it, so they land in order.
  private var saveTask: Task<Void, Never>?
  /// Page paths inside a CBZ. Empty for a PDF, which is read by page index.
  private var paths: [String] = []

  init(store: LibraryStore, mangaID: UUID, volume: Volume) {
    self.store = store
    self.mangaID = mangaID
    self.volumeID = volume.id
    self.kind = volume.kind
    self.file = store.fileURL(mangaID: mangaID, volume: volume)
    self.startPage = volume.lastPage
    self.currentPage = volume.lastPage
  }

  /// Counts the pages. Run once, when the reader appears.
  func open() async {
    let file = file
    let kind = kind
    do {
      let contents: (count: Int, paths: [String]) = try await Task.detached(priority: .userInitiated) {
        switch kind {
        case .cbz:
          let paths = try CBZReader.pagePaths(in: file)
          return (paths.count, paths)
        case .pdf:
          return (PDFReader.pageCount(of: file), [])
        }
      }.value
      guard contents.count > 0 else {
        failed = true
        return
      }
      paths = contents.paths
      pageCount = contents.count
      currentPage = min(startPage, contents.count - 1)
      try? await store.setPageCount(contents.count, mangaID: mangaID, volumeID: volumeID)
    } catch {
      failed = true
    }
  }

  /// Moves to a page and saves it, so the library can resume there.
  func show(page: Int) {
    guard page != currentPage, (0..<pageCount).contains(page) else { return }
    currentPage = page
    let previous = saveTask
    let store = store
    let mangaID = mangaID
    let volumeID = volumeID
    saveTask = Task {
      await previous?.value
      try? await store.setLastPage(page, mangaID: mangaID, volumeID: volumeID)
    }
  }

  /// Waits until every page turn has been saved.
  func flush() async {
    await saveTask?.value
  }

  /// The decoded picture of one page, or `nil` if it cannot be read.
  func pageImage(at index: Int) async -> UIImage? {
    let file = file
    let kind = kind
    let path = index < paths.count ? paths[index] : nil
    let data: Data? = await Task.detached(priority: .userInitiated) {
      switch kind {
      case .cbz:
        guard let path else { return nil }
        return try? CBZReader.pageData(at: path, in: file)
      case .pdf:
        guard let image = try? PDFReader.renderPage(at: index, of: file) else { return nil }
        return UIImage(cgImage: image).jpegData(compressionQuality: 0.9)
      }
    }.value
    return data.flatMap(UIImage.init(data:))
  }
}
