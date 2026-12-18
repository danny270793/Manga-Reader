import SwiftUI

/// Entry point. The screens are added one pull request at a time.
@main
struct MangaReaderApp: App {
  var body: some Scene {
    WindowGroup {
      RootView()
    }
  }
}

/// Placeholder until the library exists.
struct RootView: View {
  var body: some View {
    NavigationStack {
      ContentUnavailableView(
        L("libraryEmptyTitle"),
        systemImage: "books.vertical",
        description: Text(L("libraryEmptyBody"))
      )
      .navigationTitle(L("appTitle"))
    }
  }
}
