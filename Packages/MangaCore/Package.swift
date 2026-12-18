// swift-tools-version: 6.2
import PackageDescription

// Pure rules for the manga library: volumes, progress, sorting and the
// import merge. No file or network I/O here; that lives in MangaData.
let package = Package(
  name: "MangaCore",
  defaultLocalization: "en",
  platforms: [.iOS(.v26), .macOS(.v26)],
  products: [
    .library(name: "MangaCore", targets: ["MangaCore"])
  ],
  targets: [
    .target(name: "MangaCore"),
    .testTarget(name: "MangaCoreTests", dependencies: ["MangaCore"]),
  ]
)
