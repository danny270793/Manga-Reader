import Foundation

/// Problems found while reading or importing manga files.
public enum MangaDataError: Error, Equatable, LocalizedError {
  /// The file could not be opened as a CBZ or PDF.
  case unreadable(String)
  /// A CBZ has no page images.
  case noPages(String)
  /// The page is not in the archive.
  case missingPage(String)
  /// The folder or file has nothing the app can read.
  case nothingToImport
  /// iCloud did not finish downloading the file in time.
  case iCloudTimedOut(String)

  public var errorDescription: String? {
    switch self {
    case .unreadable(let name): "Could not open \(name)."
    case .noPages(let name): "\(name) has no page images."
    case .missingPage(let name): "Page \(name) is missing from the archive."
    case .nothingToImport: "There are no CBZ or PDF files to import."
    case .iCloudTimedOut(let name): "iCloud did not finish downloading \(name). Check the connection and try again."
    }
  }
}
