import Foundation
import Testing

@testable import MangaCore

@Suite("Manga")
struct MangaTests {
  private func volume(_ name: String, size: Int64 = 100) -> Volume {
    Volume(fileName: name, kind: VolumeKind(fileName: name) ?? .cbz, byteSize: size)
  }

  @Test("volumes are kept in reading order")
  func readingOrder() {
    let manga = Manga(title: "Naruto", volumes: [volume("tomo 10.cbz"), volume("tomo 2.cbz")])
    #expect(manga.volumes.map(\.fileName) == ["tomo 2.cbz", "tomo 10.cbz"])
  }

  @Test("importing the same file again keeps the id and the progress")
  func mergeKeepsProgress() {
    var first = volume("Tomo 1.cbz", size: 500)
    first.pageCount = 10
    first.lastPage = 6
    var manga = Manga(title: "Naruto", volumes: [first])

    manga.removeFile(volumeID: first.id)
    manga.merge(imported: [volume("tomo 1.CBZ", size: 700)])

    #expect(manga.volumes.count == 1)
    let kept = manga.volumes[0]
    #expect(kept.id == first.id)
    #expect(kept.lastPage == 6)
    #expect(kept.pageCount == 10)
    #expect(kept.isDownloaded)
    #expect(kept.byteSize == 700)
  }

  @Test("importing new files adds them without removing the others")
  func mergeAdds() {
    var manga = Manga(title: "Naruto", volumes: [volume("tomo 1.cbz")])
    manga.merge(imported: [volume("tomo 2.cbz")])
    #expect(manga.volumes.map(\.fileName) == ["tomo 1.cbz", "tomo 2.cbz"])
  }

  @Test("removing files keeps the metadata and the progress")
  func removeKeepsMetadata() {
    var v = volume("tomo 1.cbz", size: 300)
    v.pageCount = 20
    v.lastPage = 4
    var manga = Manga(title: "Naruto", volumes: [v])

    manga.removeFile(volumeID: v.id)

    let kept = manga.volumes[0]
    #expect(!kept.isDownloaded)
    #expect(kept.pageCount == 20)
    #expect(kept.lastPage == 4)
    #expect(manga.downloadedBytes == 0)
    #expect(manga.progress > 0)
  }

  @Test("removing all files marks every volume as not downloaded")
  func removeAll() {
    var manga = Manga(title: "Naruto", volumes: [volume("a.cbz", size: 10), volume("b.pdf", size: 20)])
    manga.removeAllFiles()
    #expect(manga.downloadedVolumes.isEmpty)
    #expect(manga.volumes.count == 2)
  }

  @Test("downloaded bytes add up only the files on the device")
  func downloadedBytes() {
    var manga = Manga(title: "Naruto", volumes: [volume("a.cbz", size: 10), volume("b.cbz", size: 20)])
    manga.removeFile(volumeID: manga.volumes[0].id)
    #expect(manga.downloadedBytes == 20)
  }

  @Test("the resume volume is the first one not finished")
  func resume() {
    var first = volume("tomo 1.cbz")
    first.pageCount = 5
    first.lastPage = 4
    let second = volume("tomo 2.cbz")
    let manga = Manga(title: "Naruto", volumes: [first, second])
    #expect(manga.resumeVolume?.id == second.id)
  }

  @Test("setting a page never goes below zero")
  func setPage() {
    let v = volume("tomo 1.cbz")
    var manga = Manga(title: "Naruto", volumes: [v])
    manga.setLastPage(-3, volumeID: v.id)
    #expect(manga.volumes[0].lastPage == 0)
  }

  @Test("removing a volume drops it and keeps the others")
  func removeVolume() {
    let a = volume("a.cbz")
    let b = volume("b.cbz")
    var manga = Manga(title: "Naruto", volumes: [a, b])
    manga.removeVolume(volumeID: a.id)
    #expect(manga.volumes.map(\.id) == [b.id])
  }

  @Test("search ignores case and accents")
  func searchByTitle() {
    let manga = Manga(title: "Pokémon", volumes: [volume("tomo 1.cbz")])
    #expect(manga.matches(search: "pokemon"))
    #expect(manga.matches(search: "  MON "))
    #expect(!manga.matches(search: "naruto"))
  }

  @Test("search also looks at the volume titles")
  func searchByVolume() {
    let manga = Manga(title: "Naruto", volumes: [volume("Special Edition.cbz")])
    #expect(manga.matches(search: "special"))
    #expect(!manga.matches(search: "cbz"))
  }

  @Test("an empty search matches every manga")
  func emptySearch() {
    let manga = Manga(title: "Naruto")
    #expect(manga.matches(search: ""))
    #expect(manga.matches(search: "   "))
  }
}
