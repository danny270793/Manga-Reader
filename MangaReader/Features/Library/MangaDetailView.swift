import MangaCore
import SwiftUI

/// The volumes of one manga, in reading order, as a grid of covers like the library.
/// A volume whose file was removed shows its cover and asks for the file again.
struct MangaDetailView: View {
  @Environment(LibraryModel.self) private var library
  let mangaID: UUID
  @State private var showImporter = false
  /// Changes after the previews are made, so the covers load again.
  @State private var coverRevision = 0

  var body: some View {
    Group {
      if let manga = library.manga(id: mangaID) {
        ScrollView {
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20)], spacing: 24) {
            ForEach(manga.volumes) { volume in
              if volume.isDownloaded {
                NavigationLink(value: ReadRoute(mangaID: mangaID, volumeID: volume.id)) {
                  VolumeCard(volume: volume, coverURL: library.volumeCoverURL(mangaID: mangaID, volumeID: volume.id))
                }
                .buttonStyle(.plain)
              } else {
                Button {
                  showImporter = true
                } label: {
                  VolumeCard(volume: volume, coverURL: library.volumeCoverURL(mangaID: mangaID, volumeID: volume.id))
                }
                .buttonStyle(.plain)
              }
            }
          }
          .padding()
          .id(coverRevision)
        }
        .fileImporter(
          isPresented: $showImporter, allowedContentTypes: ImportTypes.files, allowsMultipleSelection: true
        ) { result in
          guard case .success(let files) = result else { return }
          Task { await library.reimport(files, mangaID: mangaID) }
        }
        .navigationTitle(manga.title)
        .task {
          await library.ensureVolumeCovers(mangaID: mangaID)
          coverRevision += 1
        }
        .importProgressOverlay()
      } else {
        ContentUnavailableView(L("mangaMissingTitle"), systemImage: "questionmark.folder")
      }
    }
  }
}

/// One volume: its cover, title and progress. Grayed out when its file is not on the device.
private struct VolumeCard: View {
  let volume: Volume
  let coverURL: URL?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      AsyncImage(url: coverURL) { phase in
        if case .success(let image) = phase {
          image.resizable().scaledToFill()
        } else {
          ZStack {
            Rectangle().fill(.quaternary)
            Image(systemName: "doc.richtext")
              .font(.largeTitle)
              .foregroundStyle(.secondary)
          }
        }
      }
      .aspectRatio(0.7, contentMode: .fit)
      .clipShape(.rect(cornerRadius: 12))
      .opacity(volume.isDownloaded ? 1 : 0.45)

      Text(volume.title)
        .font(.headline)
        .lineLimit(2)
        .foregroundStyle(volume.isDownloaded ? .primary : .secondary)

      if volume.isDownloaded {
        ProgressView(value: volume.progress)
        Text(progressText)
          .font(.caption)
          .foregroundStyle(.secondary)
      } else {
        Label(L("volumeNotOnDevice"), systemImage: "arrow.down.circle")
          .font(.caption)
          .foregroundStyle(.secondary)
        Text(L("volumeImportAgain"))
          .font(.caption)
          .foregroundStyle(.tint)
      }
    }
    .accessibilityElement(children: .combine)
  }

  private var progressText: String {
    guard volume.pageCount > 0 else { return L("volumeUnread") }
    return L("volumePageFormat", min(volume.lastPage + 1, volume.pageCount), volume.pageCount)
  }
}
