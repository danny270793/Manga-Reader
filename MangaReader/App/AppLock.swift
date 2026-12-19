import Foundation
import Observation

/// Whether the lock is covering the app.
///
/// It lives outside the screens, so rebuilding them (for example when the
/// language changes) does not lock the app again.
@MainActor @Observable
final class AppLock {
  var locked: Bool

  /// Starts locked when the lock is on, so the first screen is never shown unlocked.
  init() {
    locked = UserDefaults.standard.bool(forKey: "app_biometric_unlock_enabled")
  }
}
