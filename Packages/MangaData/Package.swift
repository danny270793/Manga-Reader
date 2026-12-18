// swift-tools-version: 6.2
import PackageDescription

// Everything that touches the disk: the library file, the copied volumes,
// reading CBZ and PDF files, and the import from the Files app.
let package = Package(
  name: "MangaData",
  platforms: [.iOS(.v26), .macOS(.v26)],
  products: [
    .library(name: "MangaData", targets: ["MangaData"])
  ],
  dependencies: [
    .package(path: "../MangaCore"),
    .package(url: "https://github.com/weichsel/ZIPFoundation.git", from: "0.9.21"),
  ],
  targets: [
    .target(
      name: "MangaData",
      dependencies: [
        .product(name: "MangaCore", package: "MangaCore"),
        .product(name: "ZIPFoundation", package: "ZIPFoundation"),
      ]
    ),
    .testTarget(name: "MangaDataTests", dependencies: ["MangaData"]),
  ]
)
