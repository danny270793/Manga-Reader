import UniformTypeIdentifiers

/// The types the Files importer accepts: CBZ (a zip with a custom extension) and PDF.
enum ImportTypes {
  static let cbz = UTType(filenameExtension: "cbz") ?? .zip
  static let files: [UTType] = [cbz, .pdf]
}
