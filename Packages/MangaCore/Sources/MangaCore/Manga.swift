import Foundation

/// A manga series. It holds its volumes in reading order.
public struct Manga: Codable, Equatable, Identifiable, Sendable {
  public let id: UUID
  /// The name shown in the library. It is the name of the imported folder.
  public var title: String
  /// Volumes sorted in reading order (see `NaturalSort`).
  public private(set) var volumes: [Volume]

  public init(id: UUID = UUID(), title: String, volumes: [Volume] = []) {
    self.id = id
    self.title = title
    self.volumes = volumes.sorted { NaturalSort.isOrderedBefore($0.fileName, $1.fileName) }
  }

  /// Volumes whose file is on the device.
  public var downloadedVolumes: [Volume] {
    volumes.filter(\.isDownloaded)
  }

  /// Bytes of the files that are on the device, from the import sizes.
  public var downloadedBytes: Int64 {
    downloadedVolumes.reduce(0) { $0 + $1.byteSize }
  }

  /// Average progress over all volumes, from `0` to `1`.
  public var progress: Double {
    guard !volumes.isEmpty else { return 0 }
    return volumes.reduce(0) { $0 + $1.progress } / Double(volumes.count)
  }

  /// Whether this manga matches the text typed in the search field.
  ///
  /// It matches the manga title or any volume title, ignoring case and accents.
  /// An empty search matches every manga.
  public func matches(search: String) -> Bool {
    let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !query.isEmpty else { return true }
    let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
    if title.range(of: query, options: options) != nil { return true }
    return volumes.contains { $0.title.range(of: query, options: options) != nil }
  }

  public func volume(id: UUID) -> Volume? {
    volumes.first { $0.id == id }
  }

  /// The volume to open next: the first one not finished, or the first one.
  public var resumeVolume: Volume? {
    volumes.first { !$0.isFinished } ?? volumes.first
  }

  /// Merges freshly imported volumes into this manga.
  ///
  /// A volume with the same file name (case-insensitive) keeps its id and its
  /// progress. It is marked as downloaded again with the new size. Other
  /// volumes are added. Nothing is removed.
  public mutating func merge(imported: [Volume]) {
    for incoming in imported {
      if let index = volumes.firstIndex(where: { sameFile($0.fileName, incoming.fileName) }) {
        volumes[index].isDownloaded = true
        volumes[index].byteSize = incoming.byteSize
        volumes[index].kind = incoming.kind
      } else {
        volumes.append(incoming)
      }
    }
    volumes.sort { NaturalSort.isOrderedBefore($0.fileName, $1.fileName) }
  }

  /// Drops a volume from the manga entirely. Used to undo an import that failed.
  public mutating func removeVolume(volumeID: UUID) {
    volumes.removeAll { $0.id == volumeID }
  }

  /// Marks one volume as removed from the device. Its metadata is kept.
  public mutating func removeFile(volumeID: UUID) {
    guard let index = volumes.firstIndex(where: { $0.id == volumeID }) else { return }
    volumes[index].isDownloaded = false
  }

  /// Marks every volume as removed from the device. Metadata is kept.
  public mutating func removeAllFiles() {
    for index in volumes.indices {
      volumes[index].isDownloaded = false
    }
  }

  /// Sets the last page opened of one volume.
  public mutating func setLastPage(_ page: Int, volumeID: UUID) {
    guard let index = volumes.firstIndex(where: { $0.id == volumeID }) else { return }
    volumes[index].lastPage = max(0, page)
  }

  /// Sets the page count of one volume once its file has been read.
  public mutating func setPageCount(_ count: Int, volumeID: UUID) {
    guard let index = volumes.firstIndex(where: { $0.id == volumeID }) else { return }
    volumes[index].pageCount = max(0, count)
  }

  private func sameFile(_ a: String, _ b: String) -> Bool {
    a.caseInsensitiveCompare(b) == .orderedSame
  }
}
