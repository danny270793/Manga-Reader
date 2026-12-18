import SwiftUI

/// Entry point. The screens are added one pull request at a time.
@main
struct MangaReaderApp: App {
  @State private var library = LibraryModel()

  var body: some Scene {
    WindowGroup {
      LibraryView()
        .environment(library)
    }
  }
}
