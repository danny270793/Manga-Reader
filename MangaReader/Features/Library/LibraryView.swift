import SwiftUI
import UniformTypeIdentifiers

/// The first tab: every manga as a cover in a grid. Tap one to see its volumes.
struct LibraryView: View {
  @Environment(LibraryModel.self) private var library
  @State private var showFolderImporter = false
  @State private var showFileImporter = false

  var body: some View {
    @Bindable var library = library
    NavigationStack {
      Group {
        if library.mangas.isEmpty {
          ContentUnavailableView(
            L("libraryEmptyTitle"),
            systemImage: "books.vertical",
            description: Text(L("libraryEmptyBody")))
        } else {
          ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 20)], spacing: 24) {
              ForEach(library.mangas) { manga in
                NavigationLink(value: manga.id) {
                  MangaCard(manga: manga, coverURL: library.coverURL(for: manga.id))
                }
                .buttonStyle(.plain)
              }
            }
            .padding()
          }
        }
      }
      .navigationTitle(L("libraryTitle"))
      .navigationDestination(for: UUID.self) { id in
        MangaDetailView(mangaID: id)
      }
      .navigationDestination(for: ReadRoute.self) { route in
        ReaderView(mangaID: route.mangaID, volumeID: route.volumeID)
      }
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Menu {
            Button(L("importFolder"), systemImage: "folder") { showFolderImporter = true }
            Button(L("importFiles"), systemImage: "doc") { showFileImporter = true }
          } label: {
            Label(L("importTitle"), systemImage: "plus")
          }
        }
      }
      .fileImporter(isPresented: $showFolderImporter, allowedContentTypes: [.folder]) { result in
        guard case .success(let folder) = result else { return }
        Task { await library.importFolder(folder) }
      }
      .fileImporter(
        isPresented: $showFileImporter, allowedContentTypes: ImportTypes.files, allowsMultipleSelection: true
      ) { result in
        guard case .success(let files) = result, let first = files.first else { return }
        library.pendingFiles = files
        library.pendingTitle = first.deletingPathExtension().lastPathComponent
      }
      .alert(
        L("importFilesTitle"),
        isPresented: Binding(
          get: { !library.pendingFiles.isEmpty },
          set: { if !$0 { library.pendingFiles = [] } })
      ) {
        TextField(L("importFilesPlaceholder"), text: $library.pendingTitle)
        Button(L("cancel"), role: .cancel) {}
        Button(L("importAction")) {
          let files = library.pendingFiles
          let title = library.pendingTitle.trimmingCharacters(in: .whitespacesAndNewlines)
          library.pendingFiles = []
          Task { await library.importFiles(files, title: title) }
        }
      } message: {
        Text(L("importFilesBody"))
      }
      .alert(
        L("importTitle"),
        isPresented: Binding(get: { library.message != nil }, set: { if !$0 { library.message = nil } })
      ) {
        Button(L("done")) {}
      } message: {
        Text(library.message ?? "")
      }
      .task { await library.load() }
    }
  }
}

/// Opens one volume in the reader.
struct ReadRoute: Hashable {
  let mangaID: UUID
  let volumeID: UUID
}
