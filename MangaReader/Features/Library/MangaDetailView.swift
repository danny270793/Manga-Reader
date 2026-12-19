import MangaCore
import SwiftUI

/// The volumes of one manga, in reading order. A volume whose file was removed
/// shows its progress and asks for the file again.
struct MangaDetailView: View {
  @Environment(LibraryModel.self) private var library
  let mangaID: UUID
  @State private var showImporter = false

  var body: some View {
    Group {
      if let manga = library.manga(id: mangaID) {
        List {
          Section {
            ProgressView(value: manga.progress) {
              Text(L("mangaProgressLabel"))
            } currentValueLabel: {
              Text(manga.progress, format: .percent.precision(.fractionLength(0)))
            }
          }
          Section(L("volumesHeading")) {
            ForEach(manga.volumes) { volume in
              if volume.isDownloaded {
                NavigationLink(value: ReadRoute(mangaID: mangaID, volumeID: volume.id)) {
                  VolumeRow(volume: volume) {}
                }
              } else {
                VolumeRow(volume: volume) {
                  showImporter = true
                }
              }
            }
          }
        }
        .fileImporter(
          isPresented: $showImporter, allowedContentTypes: ImportTypes.files, allowsMultipleSelection: true
        ) { result in
          guard case .success(let files) = result else { return }
          Task { await library.reimport(files, mangaID: mangaID) }
        }
        .navigationTitle(manga.title)
      } else {
        ContentUnavailableView(L("mangaMissingTitle"), systemImage: "questionmark.folder")
      }
    }
  }
}

/// One volume: its title, its progress, and whether its file is on the device.
private struct VolumeRow: View {
  let volume: Volume
  let onImport: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(volume.title)
        .font(.body)
      if volume.isDownloaded {
        ProgressView(value: volume.progress)
        Text(progressText)
          .font(.caption)
          .foregroundStyle(.secondary)
      } else {
        Label(L("volumeNotOnDevice"), systemImage: "arrow.down.circle")
          .font(.caption)
          .foregroundStyle(.secondary)
        Button(L("volumeImportAgain"), action: onImport)
          .font(.caption)
      }
    }
    .padding(.vertical, 4)
  }

  private var progressText: String {
    guard volume.pageCount > 0 else { return L("volumeUnread") }
    return L("volumePageFormat", min(volume.lastPage + 1, volume.pageCount), volume.pageCount)
  }
}
