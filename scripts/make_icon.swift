// Draws the app icon (1024 x 1024) without any image file, so the artwork
// lives in git as code and can be regenerated with:
//   swift scripts/make_icon.swift MangaReader/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png
import AppKit
import CoreGraphics
import Foundation

let size: CGFloat = 1024
let output = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "AppIcon.png"

guard let context = CGContext(
    data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
    bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else { fatalError("could not create a bitmap context") }

// Background: a vertical gradient from deep teal to indigo.
let gradient = CGGradient(
    colorsSpace: CGColorSpaceCreateDeviceRGB(),
    colors: [
        CGColor(red: 0.07, green: 0.42, blue: 0.47, alpha: 1),
        CGColor(red: 0.21, green: 0.18, blue: 0.52, alpha: 1),
    ] as CFArray,
    locations: [0, 1]
)!
context.drawLinearGradient(
    gradient,
    start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: []
)

// An open book in white: two pages that meet at the spine.
let spineX = size / 2
let top: CGFloat = 300
let bottom: CGFloat = 720
let curve: CGFloat = 60

func page(left: Bool) -> CGPath {
    let path = CGMutablePath()
    let outer: CGFloat = left ? 170 : 854
    path.move(to: CGPoint(x: spineX, y: bottom))
    path.addQuadCurve(to: CGPoint(x: outer, y: bottom - curve), control: CGPoint(x: (spineX + outer) / 2, y: bottom + curve))
    path.addLine(to: CGPoint(x: outer, y: top - curve))
    path.addQuadCurve(to: CGPoint(x: spineX, y: top), control: CGPoint(x: (spineX + outer) / 2, y: top + curve * 0.4))
    path.closeSubpath()
    return path
}

context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
context.addPath(page(left: true))
context.addPath(page(left: false))
context.fillPath()

// Text lines on each page, in the background color, so it reads as a book.
context.setStrokeColor(CGColor(red: 0.21, green: 0.18, blue: 0.52, alpha: 0.35))
context.setLineWidth(14)
context.setLineCap(.round)
for row in 0..<4 {
    let y = top + 90 + CGFloat(row) * 80
    context.move(to: CGPoint(x: 240, y: y))
    context.addLine(to: CGPoint(x: spineX - 60, y: y - 10))
    context.move(to: CGPoint(x: spineX + 60, y: y - 10))
    context.addLine(to: CGPoint(x: 784, y: y))
}
context.strokePath()

guard let image = context.makeImage() else { fatalError("could not render the icon") }
let rep = NSBitmapImageRep(cgImage: image)
guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("could not encode the icon") }
try png.write(to: URL(fileURLWithPath: output))
print("wrote \(output)")
