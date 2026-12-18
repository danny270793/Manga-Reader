import Foundation

/// The file format of a volume. Only these two are supported.
public enum VolumeKind: String, Codable, Sendable, CaseIterable {
  /// A zip of page images (comic book archive).
  case cbz
  /// A PDF document, one page per manga page.
  case pdf

  /// The kind for a file name, or `nil` if the extension is not supported.
  public init?(fileName: String) {
    switch (fileName as NSString).pathExtension.lowercased() {
    case "cbz": self = .cbz
    case "pdf": self = .pdf
    default: return nil
    }
  }
}

/// One file of a manga: a tomo or a chapter.
///
/// The metadata (name, size, pages and progress) stays even when the file is
/// removed from the device to save space. `isDownloaded` tells the two apart.
public struct Volume: Codable, Equatable, Identifiable, Sendable {
  public let id: UUID
  /// The file name as imported, such as "Chainsaw Man - Tomo 01.cbz".
  public var fileName: String
  public var kind: VolumeKind
  /// Size of the file in bytes when it was imported.
  public var byteSize: Int64
  /// Number of pages. `0` until the file has been read once.
  public var pageCount: Int
  /// Zero-based index of the last page the reader opened.
  public var lastPage: Int
  /// `true` while the file is on the device.
  public var isDownloaded: Bool

  public init(
    id: UUID = UUID(),
    fileName: String,
    kind: VolumeKind,
    byteSize: Int64,
    pageCount: Int = 0,
    lastPage: Int = 0,
    isDownloaded: Bool = true
  ) {
    self.id = id
    self.fileName = fileName
    self.kind = kind
    self.byteSize = byteSize
    self.pageCount = pageCount
    self.lastPage = lastPage
    self.isDownloaded = isDownloaded
  }

  /// The name shown in the app: the file name without its extension.
  public var title: String {
    (fileName as NSString).deletingPathExtension
  }

  /// Share of the volume read, from `0` to `1`.
  public var progress: Double {
    guard pageCount > 0 else { return 0 }
    return Double(min(lastPage + 1, pageCount)) / Double(pageCount)
  }

  /// `true` once the last page has been opened.
  public var isFinished: Bool {
    pageCount > 0 && lastPage >= pageCount - 1
  }
}
