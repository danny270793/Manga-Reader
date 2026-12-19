import StoreKit
import SwiftUI

/// The Settings tab: the lock, the language and the theme.
struct SettingsView: View {
  @Environment(Preferences.self) private var prefs
  @Environment(\.requestReview) private var requestReview
  @State private var notice: String?

  var body: some View {
    @Bindable var prefs = prefs
    NavigationStack {
      Form {
        Section(L("settingsSecuritySection")) {
          Toggle(isOn: Binding(get: { prefs.biometricUnlock }, set: { on in Task { await setBiometric(on) } })) {
            VStack(alignment: .leading, spacing: 2) {
              Text(L("settingsBiometricUnlockTitle"))
              Text(L(prefs.biometricAvailable ? "settingsBiometricUnlockSubtitle" : "settingsBiometricUnavailable"))
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
          .disabled(!prefs.biometricAvailable && !prefs.biometricUnlock)
        }

        Section(L("settingsDataSection")) {
          NavigationLink(L("dataTitle")) {
            DataView()
          }
        }

        Section(L("settingsAppearance")) {
          Picker(L("settingsLanguage"), selection: $prefs.language) {
            ForEach(AppLanguage.allCases) { language in
              Text(language.label).tag(language)
            }
          }
          Picker(L("settingsTheme"), selection: $prefs.theme) {
            ForEach(AppTheme.allCases) { theme in
              Text(theme.label).tag(theme)
            }
          }
        }

        Section(L("settingsAboutSection")) {
          NavigationLink(L("aboutApp")) { LegalView(kind: .about) }
          Button(L("rateApp")) { requestReview() }
          NavigationLink(L("privacyPolicy")) { LegalView(kind: .privacy) }
          NavigationLink(L("termsOfUse")) { LegalView(kind: .terms) }
        }
      }
      .navigationTitle(L("tabSettings"))
      .alert(
        L("tabSettings"),
        isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })
      ) {
        Button(L("done")) {}
      } message: {
        Text(notice ?? "")
      }
    }
  }

  /// Turning the lock on asks for Face ID first, so the user sees it works.
  private func setBiometric(_ on: Bool) async {
    guard on else {
      prefs.biometricUnlock = false
      return
    }
    guard prefs.biometricAvailable else {
      notice = L("settingsBiometricUnavailable")
      return
    }
    if await prefs.authenticate(reason: L("settingsBiometricAuthReason")) {
      prefs.biometricUnlock = true
    }
  }
}
