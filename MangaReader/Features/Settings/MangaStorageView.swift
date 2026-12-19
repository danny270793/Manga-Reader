import MangaCore
import MangaData
import SwiftUI

/// The storage of one manga: its total, then one row per volume.
/// Swipe a volume to delete its file. The volume and its progress stay, so
/// it can be imported again.
struct MangaStorageView: View {
  @Environment(LibraryModel.self) private var library
  let mangaID: UUID
  @State private var usage = StorageUsage.empty
  @State private var pendingVolume: Volume?
  @State private var confirmRemoveAll = false

  var body: some View {
    Group {
      if let manga = library.manga(id: mangaID) {
        List {
          Section {
            LabeledContent(L("dataMangaSize"), value: usage.total.formatted(.byteCount(style: .file)))
          }

          Section(L("volumesHeading")) {
            ForEach(manga.volumes) { volume in
              LabeledContent(volume.title) {
                if volume.isDownloaded {
                  Text((usage.volumes[volume.id] ?? 0).formatted(.byteCount(style: .file)))
                    .foregroundStyle(.secondary)
                } else {
                  Text(L("volumeNotOnDevice"))
                    .foregroundStyle(.secondary)
                }
              }
              .swipeActions {
                if volume.isDownloaded {
                  Button(L("dataDeleteAction"), role: .destructive) {
                    pendingVolume = volume
                  }
                }
              }
            }
          }

          if !manga.downloadedVolumes.isEmpty {
            Section {
              Button(L("dataRemoveFiles"), role: .destructive) {
                confirmRemoveAll = true
              }
            }
          }
        }
        .navigationTitle(manga.title)
        .confirmationDialog(
          pendingVolume.map { L("dataConfirmRemoveVolumeTitle", $0.title) } ?? "",
          isPresented: Binding(get: { pendingVolume != nil }, set: { if !$0 { pendingVolume = nil } }),
          titleVisibility: .visible,
          presenting: pendingVolume
        ) { volume in
          Button(L("dataDeleteAction"), role: .destructive) {
            Task {
              await library.removeFiles(mangaID: mangaID, volumeID: volume.id)
              await reload()
            }
          }
        } message: { _ in
          Text(L("dataConfirmRemoveVolumeBody"))
        }
        .confirmationDialog(
          L("dataConfirmRemoveFilesTitle", manga.title),
          isPresented: $confirmRemoveAll,
          titleVisibility: .visible
        ) {
          Button(L("dataRemoveAction"), role: .destructive) {
            Task {
              await library.removeFiles(mangaID: mangaID)
              await reload()
            }
          }
        } message: {
          Text(L("dataConfirmRemoveFilesBody"))
        }
      } else {
        ContentUnavailableView(L("mangaMissingTitle"), systemImage: "questionmark.folder")
      }
    }
    .task { await reload() }
  }

  private func reload() async {
    usage = await library.storageUsage(for: mangaID)
  }
}
