import MangaCore
import MangaData
import SwiftUI

/// Storage: the total on the device, then one row per manga.
/// Swipe a row to delete the manga. Tap a row to see its volumes.
struct DataView: View {
  @Environment(LibraryModel.self) private var library
  @State private var usage: [UUID: StorageUsage] = [:]
  @State private var pendingDelete: Manga?

  private var totalBytes: Int64 {
    usage.values.reduce(0) { $0 + $1.total }
  }

  var body: some View {
    List {
      Section {
        LabeledContent(L("dataTotal"), value: totalBytes.formatted(.byteCount(style: .file)))
      }

      if library.mangas.isEmpty {
        Section {
          Text(L("dataEmpty"))
            .foregroundStyle(.secondary)
        }
      } else {
        Section {
          ForEach(library.mangas) { manga in
            NavigationLink(value: manga.id) {
              LabeledContent(manga.title) {
                Text((usage[manga.id]?.total ?? 0).formatted(.byteCount(style: .file)))
                  .foregroundStyle(.secondary)
              }
            }
            .swipeActions {
              Button(L("dataDeleteAction"), role: .destructive) {
                pendingDelete = manga
              }
            }
          }
        }
      }
    }
    .navigationTitle(L("dataTitle"))
    .navigationDestination(for: UUID.self) { id in
      MangaStorageView(mangaID: id)
    }
    .task { await reload() }
    .refreshable { await reload() }
    .confirmationDialog(
      pendingDelete.map { L("dataConfirmDeleteTitle", $0.title) } ?? "",
      isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
      titleVisibility: .visible,
      presenting: pendingDelete
    ) { manga in
      Button(L("dataDeleteAction"), role: .destructive) {
        Task {
          await library.deleteManga(id: manga.id)
          await reload()
        }
      }
    } message: { _ in
      Text(L("dataConfirmDeleteBody"))
    }
  }

  private func reload() async {
    usage = await library.storageUsage()
  }
}
