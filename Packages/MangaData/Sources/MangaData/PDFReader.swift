import CoreGraphics
import Foundation
import PDFKit

/// Reads a PDF volume: one PDF page is one manga page.
public enum PDFReader {
  /// Number of pages, or `0` if the file is not a readable PDF.
  public static func pageCount(of url: URL) -> Int {
    PDFDocument(url: url)?.pageCount ?? 0
  }

  /// Draws one page on a white background, scaled so its longest side is `maxSide` pixels.
  public static func renderPage(at index: Int, of url: URL, maxSide: CGFloat = 1600) throws -> CGImage {
    guard let document = PDFDocument(url: url), let page = document.page(at: index) else {
      throw MangaDataError.unreadable(url.lastPathComponent)
    }
    let box = page.bounds(for: .mediaBox)
    // A page with no size cannot be scaled; this also avoids dividing by zero.
    guard box.width > 0, box.height > 0 else {
      throw MangaDataError.unreadable(url.lastPathComponent)
    }
    let scale = maxSide / max(box.width, box.height)
    let width = Int((box.width * scale).rounded())
    let height = Int((box.height * scale).rounded())
    guard
      let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
    else {
      throw MangaDataError.unreadable(url.lastPathComponent)
    }
    context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.scaleBy(x: scale, y: scale)
    page.draw(with: .mediaBox, to: context)
    guard let image = context.makeImage() else {
      throw MangaDataError.unreadable(url.lastPathComponent)
    }
    return image
  }
}
