import LocalAuthentication
import SwiftUI

/// The language the app shows. `system` follows the device.
enum AppLanguage: String, CaseIterable, Identifiable {
  case system, en, es
  var id: String { rawValue }
  var code: String? { self == .system ? nil : rawValue }
  var label: String {
    switch self {
    case .system: L("settingsLanguageSystem")
    case .en: L("settingsLanguageEnglish")
    case .es: L("settingsLanguageSpanish")
    }
  }
}

/// Light, dark or the device setting.
enum AppTheme: String, CaseIterable, Identifiable {
  case system, light, dark
  var id: String { rawValue }
  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
  var label: String {
    switch self {
    case .system: L("settingsThemeSystem")
    case .light: L("settingsThemeLight")
    case .dark: L("settingsThemeDark")
    }
  }
}

/// The choices made in Settings, kept in `UserDefaults`.
@MainActor @Observable
final class Preferences {
  private let defaults = UserDefaults.standard

  var language: AppLanguage {
    didSet {
      defaults.set(language.rawValue, forKey: "app_language_preference")
      L10n.apply(language)
    }
  }

  var theme: AppTheme {
    didSet { defaults.set(theme.rawValue, forKey: "app_theme_preference") }
  }

  /// Ask for Face ID or Touch ID each time the app opens or comes back.
  var biometricUnlock: Bool {
    didSet { defaults.set(biometricUnlock, forKey: "app_biometric_unlock_enabled") }
  }

  init() {
    language = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "app_language_preference") ?? "") ?? .system
    theme = AppTheme(rawValue: UserDefaults.standard.string(forKey: "app_theme_preference") ?? "") ?? .system
    biometricUnlock = UserDefaults.standard.bool(forKey: "app_biometric_unlock_enabled")
    L10n.apply(language)
  }

  /// The device has Face ID or Touch ID set up.
  var biometricAvailable: Bool {
    LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
  }

  /// The device can ask for Face ID, Touch ID or the passcode.
  var canAuthenticate: Bool {
    LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil)
  }

  /// Asks for Face ID or Touch ID, and the passcode if biometrics fail or are locked out.
  func authenticate(reason: String) async -> Bool {
    let context = LAContext()
    return (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
  }
}
