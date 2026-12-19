import MangaCore
import MangaData
import SwiftUI

/// How much space each manga takes, and the two ways to free it.
///
/// Remove files: deletes the copies and keeps the manga, its volumes and progress.
/// Delete manga: deletes everything about the manga.
struct DataView: View {
  @Environment(LibraryModel.self) private var library
  @State private var usage: [UUID: StorageUsage] = [:]
  @State private var pending: PendingAction?

  /// Something the user must confirm before it happens.
  private enum PendingAction: Identifiable {
    case removeFiles(mangaID: UUID, title: String)
    case deleteManga(mangaID: UUID, title: String)
    case removeVolume(mangaID: UUID, volumeID: UUID, title: String)

    var id: String {
      switch self {
      case .removeFiles(let id, _): "files-\(id)"
      case .deleteManga(let id, _): "delete-\(id)"
      case .removeVolume(_, let id, _): "volume-\(id)"
      }
    }
  }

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
      }

      ForEach(library.mangas) { manga in
        let mine = usage[manga.id] ?? .empty
        Section {
          LabeledContent(L("dataMangaSize"), value: mine.total.formatted(.byteCount(style: .file)))

          ForEach(manga.volumes) { volume in
            if volume.isDownloaded {
              LabeledContent(volume.title) {
                Text((mine.volumes[volume.id] ?? 0).formatted(.byteCount(style: .file)))
                  .foregroundStyle(.secondary)
              }
              .swipeActions {
                Button(L("dataRemoveVolume"), role: .destructive) {
                  pending = .removeVolume(mangaID: manga.id, volumeID: volume.id, title: volume.title)
                }
              }
            } else {
              LabeledContent(volume.title) {
                Text(L("volumeNotOnDevice"))
                  .foregroundStyle(.secondary)
              }
            }
          }

          if !manga.downloadedVolumes.isEmpty {
            Button(L("dataRemoveFiles")) {
              pending = .removeFiles(mangaID: manga.id, title: manga.title)
            }
          }
          Button(L("dataDeleteManga"), role: .destructive) {
            pending = .deleteManga(mangaID: manga.id, title: manga.title)
          }
        } header: {
          Text(manga.title)
        }
      }
    }
    .navigationTitle(L("dataTitle"))
    .task { await reload() }
    .refreshable { await reload() }
    .confirmationDialog(
      pending.map(title) ?? "",
      isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
      titleVisibility: .visible,
      presenting: pending
    ) { action in
      Button(confirmLabel(for: action), role: .destructive) {
        Task { await perform(action) }
      }
    } message: { action in
      Text(message(for: action))
    }
  }

  private func reload() async {
    usage = await library.storageUsage()
  }

  private func perform(_ action: PendingAction) async {
    switch action {
    case .removeFiles(let id, _):
      await library.removeFiles(mangaID: id)
    case .deleteManga(let id, _):
      await library.deleteManga(id: id)
    case .removeVolume(let mangaID, let volumeID, _):
      await library.removeFiles(mangaID: mangaID, volumeID: volumeID)
    }
    await reload()
  }

  private func title(for action: PendingAction) -> String {
    switch action {
    case .removeFiles(_, let title): L("dataConfirmRemoveFilesTitle", title)
    case .deleteManga(_, let title): L("dataConfirmDeleteTitle", title)
    case .removeVolume(_, _, let title): L("dataConfirmRemoveVolumeTitle", title)
    }
  }

  private func message(for action: PendingAction) -> String {
    switch action {
    case .removeFiles: L("dataConfirmRemoveFilesBody")
    case .deleteManga: L("dataConfirmDeleteBody")
    case .removeVolume: L("dataConfirmRemoveVolumeBody")
    }
  }

  private func confirmLabel(for action: PendingAction) -> String {
    switch action {
    case .removeFiles, .removeVolume: L("dataRemoveAction")
    case .deleteManga: L("dataDeleteAction")
    }
  }
}
