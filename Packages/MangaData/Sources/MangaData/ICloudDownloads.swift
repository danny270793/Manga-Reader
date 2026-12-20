import Foundation

/// Makes files that live in iCloud Drive readable on the device before they are copied.
///
/// iCloud keeps a file it has not downloaded as a hidden placeholder named
/// `.Name.pdf.icloud`. Picking a file in the Files app can return a file that
/// is still downloading. Either way the import waits here until each file is
/// ready, and reports how many are done.
public enum ICloudDownloads {
  /// Makes every file ready, one after another, and reports `(done, total)`.
  ///
  /// Returns the real file URLs, in the same order as `urls`. A placeholder
  /// such as `.Tomo 27.pdf.icloud` becomes `Tomo 27.pdf`. Files that are not in
  /// iCloud are returned unchanged. Cancelling the task stops the wait.
  public static func ensureReady(
    _ urls: [URL],
    progress: @Sendable (Int, Int) -> Void
  ) async throws -> [URL] {
    var real: [URL] = []
    progress(0, urls.count)
    for (index, url) in urls.enumerated() {
      let target = realURL(for: url)
      try await waitUntilReady(requested: url, real: target)
      real.append(target)
      progress(index + 1, urls.count)
    }
    return real
  }

  /// The name a placeholder will have once it is downloaded: `.Tomo 27.pdf.icloud` becomes `Tomo 27.pdf`.
  /// Any other URL is returned unchanged.
  public static func realURL(for url: URL) -> URL {
    guard isPlaceholder(url) else { return url }
    let name = url.lastPathComponent
    let original = String(name.dropFirst().dropLast(".icloud".count))
    return url.deletingLastPathComponent().appending(path: original)
  }

  /// `true` for a hidden iCloud placeholder such as `.Tomo 27.pdf.icloud`.
  public static func isPlaceholder(_ url: URL) -> Bool {
    let name = url.lastPathComponent
    return name.hasPrefix(".") && name.hasSuffix(".icloud") && name.count > ".icloud".count + 1
  }

  /// Asks iCloud for the file, then waits until the real file is on the device.
  private static func waitUntilReady(requested: URL, real: URL) async throws {
    let fileManager = FileManager.default
    let source = fileManager.fileExists(atPath: requested.path) ? requested : real
    // Fails for files that are not in iCloud. That is fine: they are already here.
    try? fileManager.startDownloadingUbiquitousItem(at: source)
    while true {
      try Task.checkCancellation()
      if fileManager.fileExists(atPath: real.path), isReady(real) {
        return
      }
      try await Task.sleep(for: .milliseconds(500))
    }
  }

  /// A file is ready when it is not in iCloud, or iCloud has it on the device.
  private static func isReady(_ url: URL) -> Bool {
    guard let values = try? url.resourceValues(
      forKeys: [.isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey])
    else { return false }
    guard values.isUbiquitousItem == true else { return true }
    let status = values.ubiquitousItemDownloadingStatus
    return status == .current || status == .downloaded
  }
}
