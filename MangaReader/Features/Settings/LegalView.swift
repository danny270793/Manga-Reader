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
          DeveloperCard()
          DeveloperLink(L("aboutDeveloperGithub"), image: "brand-github", url: "https://github.com/danny270793")
          DeveloperLink(L("aboutDeveloperYoutube"), image: "brand-youtube", url: "https://www.youtube.com/channel/UC5MAQWU2s2VESTXaUo-ysgg")
          DeveloperLink(L("aboutDeveloperLinkedin"), image: "brand-linkedin", url: "https://www.linkedin.com/in/danny270793/")
          DeveloperLink(L("aboutDeveloperWebsite"), systemImage: "globe", url: "https://danny270793.github.io/")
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

private struct DeveloperCard: View {
  var body: some View {
    HStack(spacing: 16) {
      AsyncImage(url: URL(string: "https://danny270793.github.io/astro/profile.BnB2PHPK_1xtFya.webp")) { image in
        image.resizable().scaledToFill()
      } placeholder: {
        Color.secondary.opacity(0.2)
      }
      .frame(width: 64, height: 64)
      .clipShape(Circle())
      VStack(alignment: .leading, spacing: 2) {
        Text("Danny Vaca").font(.headline)
        Link("danny270793@icloud.com", destination: URL(string: "mailto:danny270793@icloud.com")!)
          .font(.subheadline)
      }
    }
    .padding(.vertical, 4)
  }
}

private struct DeveloperLink: View {
  enum Icon {
    case asset(String)
    case system(String)
  }

  let title: String
  let icon: Icon
  let url: URL

  init(_ title: String, image: String, url: String) {
    self.title = title
    self.icon = .asset(image)
    self.url = URL(string: url)!
  }

  init(_ title: String, systemImage: String, url: String) {
    self.title = title
    self.icon = .system(systemImage)
    self.url = URL(string: url)!
  }

  var body: some View {
    Link(destination: url) {
      switch icon {
      case .asset(let name):
        Label { Text(title) } icon: { Image(name) }
      case .system(let name):
        Label(title, systemImage: name)
      }
    }
  }
}
