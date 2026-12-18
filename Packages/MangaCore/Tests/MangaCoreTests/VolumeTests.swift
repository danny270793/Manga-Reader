import Testing

@testable import MangaCore

@Suite("Volume")
struct VolumeTests {
  @Test("kind comes from the extension, in any case")
  func kindFromExtension() {
    #expect(VolumeKind(fileName: "tomo 1.cbz") == .cbz)
    #expect(VolumeKind(fileName: "TOMO 1.PDF") == .pdf)
    #expect(VolumeKind(fileName: "notes.txt") == nil)
    #expect(VolumeKind(fileName: "no-extension") == nil)
  }

  @Test("title drops the extension")
  func title() {
    let volume = Volume(fileName: "Chainsaw Man - Tomo 01.cbz", kind: .cbz, byteSize: 1)
    #expect(volume.title == "Chainsaw Man - Tomo 01")
  }

  @Test("progress is the share of pages opened")
  func progress() {
    var volume = Volume(fileName: "a.cbz", kind: .cbz, byteSize: 1, pageCount: 4)
    #expect(volume.progress == 0.25)
    volume.lastPage = 3
    #expect(volume.progress == 1)
    #expect(volume.isFinished)
  }

  @Test("a volume never read has no progress")
  func unreadVolume() {
    let volume = Volume(fileName: "a.cbz", kind: .cbz, byteSize: 1)
    #expect(volume.progress == 0)
    #expect(!volume.isFinished)
  }
}
