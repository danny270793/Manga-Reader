import SwiftUI

/// About, privacy policy and terms of use. All text is in the String Catalog.
struct LegalView: View {
  enum Kind { case about, privacy, terms }
  let kind: Kind

  private var version: String {
    let info = Bundle.main.infoDictionary
    return "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
  }

  var body: some View {
    List {
      switch kind {
      case .about:
        Section {
          VStack(spacing: 10) {
            Image(systemName: "books.vertical.fill")
              .font(.system(size: 52))
              .foregroundStyle(.tint)
            Text(L("appTitle"))
              .font(.title2.bold())
            Text(L("aboutTagline"))
              .foregroundStyle(.secondary)
              .multilineTextAlignment(.center)
          }
          .frame(maxWidth: .infinity)
          .listRowBackground(Color.clear)
        }
        Section {
          LabeledContent(L("aboutVersion"), value: version)
        }
        Section(L("aboutFeaturesHeading")) {
          Label(L("aboutBulletOffline"), systemImage: "wifi.slash")
          Label(L("aboutBulletFormats"), systemImage: "doc.richtext")
          Label(L("aboutBulletProgress"), systemImage: "bookmark")
        }
        Section(L("aboutDeveloperHeading")) {
          Link(L("aboutDeveloperGithub"), destination: URL(string: "https://github.com/danny270793")!)
          Link(L("aboutDeveloperWebsite"), destination: URL(string: "https://danny270793.github.io/")!)
          Link(L("aboutDeveloperYoutube"), destination: URL(string: "https://www.youtube.com/channel/UC5MAQWU2s2VESTXaUo-ysgg")!)
          Link(L("aboutDeveloperLinkedin"), destination: URL(string: "https://www.linkedin.com/in/danny270793/")!)
        }
      case .privacy:
        Section {
          Text(L("privacyTagline"))
            .foregroundStyle(.secondary)
        }
        block("privacyDataTitle", "privacyDataBody")
        block("privacyNetworkTitle", "privacyNetworkBody")
        block("privacyBackupTitle", "privacyBackupBody")
        block("privacyLockTitle", "privacyLockBody")
      case .terms:
        Section {
          Text(L("termsTagline"))
            .foregroundStyle(.secondary)
        }
        block("termsRightsTitle", "termsRightsBody")
        block("termsDisclaimerTitle", "termsDisclaimerBody")
        block("termsLiabilityTitle", "termsLiabilityBody")
        block("termsChangesTitle", "termsChangesBody")
      }
    }
    .navigationTitle(L(title))
  }

  private var title: String {
    switch kind {
    case .about: "aboutApp"
    case .privacy: "privacyPolicy"
    case .terms: "termsOfUse"
    }
  }

  private func block(_ heading: String, _ body: String) -> some View {
    Section(L(heading)) {
      Text(L(body))
    }
  }
}
