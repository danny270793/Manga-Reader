import SwiftUI

/// Entry point: the library and the settings, behind the optional biometric lock.
@main
struct MangaReaderApp: App {
  @State private var library = LibraryModel()
  @State private var prefs = Preferences()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(library)
        .environment(prefs)
        .environment(\.locale, L10n.locale)
        .preferredColorScheme(prefs.theme.colorScheme)
        // Rebuild every screen when the language changes, so all strings refresh.
        .id(prefs.language)
    }
  }
}

/// The tabs, plus the lock. The lock is checked on launch and each time the app comes back.
struct RootView: View {
  @Environment(Preferences.self) private var prefs
  @Environment(\.scenePhase) private var scenePhase
  @State private var locked = false
  @State private var wasBackgrounded = false

  var body: some View {
    TabView {
      Tab(L("tabLibrary"), systemImage: "books.vertical") {
        LibraryView()
      }
      Tab(L("tabSettings"), systemImage: "gearshape") {
        SettingsView()
      }
    }
    .overlay {
      if locked {
        BiometricLockView { locked = false }
          .transition(.opacity)
      }
    }
    .animation(.smooth, value: locked)
    .onAppear {
      if prefs.biometricUnlock && prefs.biometricAvailable { locked = true }
    }
    .onChange(of: scenePhase) { _, phase in
      if phase == .background {
        wasBackgrounded = true
      } else if phase == .active, wasBackgrounded {
        wasBackgrounded = false
        if prefs.biometricUnlock && prefs.biometricAvailable { locked = true }
      }
    }
  }
}
