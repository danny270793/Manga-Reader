# Agent instructions

Native SwiftUI app for iOS 26 that reads CBZ and PDF manga offline. It follows the layout of the sibling Wallet app (`Wallet/swift`).

```
MangaReader/          app target: App, Features, Components, Resources
Packages/MangaCore/   pure rules (no I/O), unit tested
Packages/MangaData/   file storage, CBZ/PDF reading, import
scripts/              make_icon.swift (the app icon is drawn in code)
```

- Strings live in `MangaReader/Resources/Localizable.xcstrings` (English and Spanish). Add both languages for every key.
- Files on disk are the user's manga. Never delete them except through an explicit user action.
- Before a change is done: `swift test` in each package, and `xcodebuild -project MangaReader.xcodeproj -scheme MangaReader -destination 'platform=iOS Simulator,name=iPhone 18 Pro' build`.

## Git

- Nothing goes straight to `main`. Each change is a branch and a pull request.
- One commit per file, Conventional Commits (`feat(library): ...`, `fix(viewer): ...`).
- Commit author: Danny Vaca <danny270793@icloud.com>.
- Pull request bodies use `.github/PULL_REQUEST_TEMPLATE.md`.
