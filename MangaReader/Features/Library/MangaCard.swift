import MangaCore
import SwiftUI

/// One manga in the library grid: its cover, title, progress and how much is on the device.
struct MangaCard: View {
  let manga: Manga
  let coverURL: URL?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      AsyncImage(url: coverURL) { phase in
        if case .success(let image) = phase {
          image.resizable().scaledToFill()
        } else {
          ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "book.closed")
              .font(.largeTitle)
              .foregroundStyle(.secondary)
          }
        }
      }
      .aspectRatio(0.7, contentMode: .fit)
      .clipShape(.rect(cornerRadius: 12))

      Text(manga.title)
        .font(.headline)
        .lineLimit(2)

      ProgressView(value: manga.progress)

      Text(L("mangaOnDeviceFormat", manga.downloadedVolumes.count, manga.volumes.count))
        .font(.caption)
        .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .combine)
  }
}
