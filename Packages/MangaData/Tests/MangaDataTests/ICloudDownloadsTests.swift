import Foundation
import Testing

@testable import MangaData

@Suite("ICloudDownloads")
struct ICloudDownloadsTests {
  @Test("a placeholder is recognised and maps back to the real file name")
  func placeholderName() {
    let folder = URL(fileURLWithPath: "/tmp/Manga/Naruto", isDirectory: true)
    let placeholder = folder.appending(path: ".JK TOMO 27 237-245.PDF.icloud")

    #expect(ICloudDownloads.isPlaceholder(placeholder))
    #expect(ICloudDownloads.realURL(for: placeholder).lastPathComponent == "JK TOMO 27 237-245.PDF")
  }

  @Test("an ordinary file is left as it is")
  func ordinaryFile() {
    let file = URL(fileURLWithPath: "/tmp/Manga/Naruto/tomo 1.cbz")

    #expect(!ICloudDownloads.isPlaceholder(file))
    #expect(ICloudDownloads.realURL(for: file) == file)
  }

  @Test("a file that is not in iCloud is ready at once, and progress is reported")
  func localFilesAreReady() async throws {
    let dir = try Fixtures.temporaryDirectory()
    let first = dir.appending(path: "tomo 1.cbz")
    let second = dir.appending(path: "tomo 2.cbz")
    try Fixtures.makeCBZ(at: first, pages: ["1.jpg"])
    try Fixtures.makeCBZ(at: second, pages: ["1.jpg"])

    let reported = Recorder()
    let ready = try await ICloudDownloads.ensureReady([first, second]) { done, total in
      reported.record(done, total)
    }

    #expect(ready == [first, second])
    #expect(reported.values == [(0, 2), (1, 2), (2, 2)].map { "\($0.0)/\($0.1)" })
  }
}

/// Collects progress values from the synchronous callback.
private final class Recorder: @unchecked Sendable {
  private let lock = NSLock()
  private var items: [String] = []

  func record(_ done: Int, _ total: Int) {
    lock.lock()
    defer { lock.unlock() }
    items.append("\(done)/\(total)")
  }

  var values: [String] {
    lock.lock()
    defer { lock.unlock() }
    return items
  }
}
