import SwiftUI

/// Covers the app until Face ID or Touch ID passes. If biometrics are off in
/// Settings, or the device has no passcode at all, it opens at once.
struct BiometricLockView: View {
  @Environment(Preferences.self) private var prefs
  let onUnlocked: () -> Void
  @State private var busy = false

  var body: some View {
    VStack(spacing: 20) {
      Image(systemName: "lock.fill")
        .font(.system(size: 52))
        .foregroundStyle(.tint)
      Text(L("biometricLockTitle"))
        .font(.title2.bold())
      Text(L("biometricLockBody"))
        .multilineTextAlignment(.center)
        .foregroundStyle(.secondary)
      Button {
        Task { await unlock() }
      } label: {
        Label(L("biometricLockUnlockButton"), systemImage: "faceid")
          .padding(.horizontal, 8)
      }
      .buttonStyle(.glassProminent)
      .controlSize(.large)
      .disabled(busy)
    }
    .padding(32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.background)
    .task { await unlock() }
  }

  private func unlock() async {
    guard !busy else { return }
    busy = true
    defer { busy = false }
    if !prefs.biometricUnlock || !prefs.canAuthenticate {
      onUnlocked()
      return
    }
    if await prefs.authenticate(reason: L("settingsBiometricResumeReason")) { onUnlocked() }
  }
}
