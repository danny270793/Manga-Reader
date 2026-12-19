import SwiftUI

/// Entry point: the library and the settings, behind the optional biometric lock.
@main
struct MangaReaderApp: App {
  @State private var library = LibraryModel()
  @State private var prefs = Preferences()
  @State private var lock = AppLock()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(library)
        .environment(prefs)
        .environment(lock)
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
  @Environment(AppLock.self) private var lock
  @Environment(\.scenePhase) private var scenePhase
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
      if lock.locked {
        BiometricLockView { lock.locked = false }
          .transition(.opacity)
      }
    }
    .animation(.smooth, value: lock.locked)
    .onChange(of: scenePhase) { _, phase in
      if phase == .background {
        wasBackgrounded = true
      } else if phase == .active, wasBackgrounded {
        wasBackgrounded = false
        if prefs.biometricUnlock && prefs.canAuthenticate { lock.locked = true }
      }
    }
  }
}
