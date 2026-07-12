// Generates AppIcon.appiconset PNGs for iCopy.
// Usage: swift Tools/make-icon.swift iCopy/Assets.xcassets/AppIcon.appiconset

import AppKit

let outputDir = URL(fileURLWithPath: CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "iCopy/Assets.xcassets/AppIcon.appiconset")

func drawIcon(canvas: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: canvas, height: canvas))
    image.lockFocus()
    defer { image.unlockFocus() }

    let s = canvas / 1024.0

    // Backplate: macOS icon-grid rounded rect (824pt on the 1024 canvas).
    let plateRect = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let plate = NSBezierPath(roundedRect: plateRect, xRadius: 186 * s, yRadius: 186 * s)

    NSGraphicsContext.saveGraphicsState()
    let plateShadow = NSShadow()
    plateShadow.shadowColor = NSColor.black.withAlphaComponent(0.30)
    plateShadow.shadowOffset = NSSize(width: 0, height: -12 * s)
    plateShadow.shadowBlurRadius = 24 * s
    plateShadow.set()
    NSColor(calibratedRed: 0.16, green: 0.22, blue: 0.85, alpha: 1).setFill()
    plate.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(colors: [
        NSColor(calibratedRed: 0.38, green: 0.56, blue: 1.00, alpha: 1),
        NSColor(calibratedRed: 0.22, green: 0.30, blue: 0.96, alpha: 1),
        NSColor(calibratedRed: 0.16, green: 0.16, blue: 0.78, alpha: 1),
    ])?.draw(in: plate, angle: -90)

    // Soft highlight across the upper half of the plate.
    NSGraphicsContext.saveGraphicsState()
    plate.addClip()
    NSGradient(colors: [
        NSColor.white.withAlphaComponent(0.28),
        NSColor.white.withAlphaComponent(0.0),
    ])?.draw(in: NSRect(x: 100 * s, y: 512 * s, width: 824 * s, height: 412 * s), angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // History cards peeking out behind the board.
    func card(_ rect: NSRect, radius: CGFloat, color: NSColor, shadowAlpha: CGFloat) {
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(shadowAlpha)
        shadow.shadowOffset = NSSize(width: 0, height: -10 * s)
        shadow.shadowBlurRadius = 22 * s
        shadow.set()
        color.setFill()
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    card(NSRect(x: 292 * s, y: 296 * s, width: 440 * s, height: 480 * s), radius: 56 * s,
         color: NSColor.white.withAlphaComponent(0.32), shadowAlpha: 0.10)
    card(NSRect(x: 264 * s, y: 268 * s, width: 496 * s, height: 500 * s), radius: 60 * s,
         color: NSColor.white.withAlphaComponent(0.55), shadowAlpha: 0.12)

    // Front board.
    let boardRect = NSRect(x: 232 * s, y: 210 * s, width: 560 * s, height: 540 * s)
    card(boardRect, radius: 68 * s, color: .white, shadowAlpha: 0.22)

    // Clipboard clip.
    let clipOuter = NSRect(x: 432 * s, y: 690 * s, width: 160 * s, height: 108 * s)
    let clip = NSBezierPath(roundedRect: clipOuter, xRadius: 40 * s, yRadius: 40 * s)
    NSGraphicsContext.saveGraphicsState()
    let clipShadow = NSShadow()
    clipShadow.shadowColor = NSColor.black.withAlphaComponent(0.18)
    clipShadow.shadowOffset = NSSize(width: 0, height: -6 * s)
    clipShadow.shadowBlurRadius = 10 * s
    clipShadow.set()
    NSColor(calibratedRed: 0.83, green: 0.88, blue: 1.00, alpha: 1).setFill()
    clip.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSColor(calibratedRed: 0.62, green: 0.72, blue: 0.99, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 484 * s, y: 726 * s, width: 56 * s, height: 56 * s)).fill()

    // Content bars on the board: three neutral lines and one accent line.
    let barX = 300 * s
    let barWidths: [CGFloat] = [424, 328, 424, 232]
    for (index, width) in barWidths.enumerated() {
        let y = (588 - CGFloat(index) * 96) * s
        let isAccent = index == 3
        let color = isAccent
            ? NSColor(calibratedRed: 0.26, green: 0.42, blue: 1.0, alpha: 1)
            : NSColor(calibratedRed: 0.82, green: 0.85, blue: 0.92, alpha: 1)
        color.setFill()
        NSBezierPath(
            roundedRect: NSRect(x: barX, y: y, width: width * s, height: 44 * s),
            xRadius: 22 * s, yRadius: 22 * s
        ).fill()
    }

    return image
}

func writePNG(_ image: NSImage, pixels: Int, to url: URL) throws {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: pixels)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    guard let data = rep.representation(using: .png, properties: [:]) else {
        fatalError("PNG encode failed for \(pixels)px")
    }
    try data.write(to: url)
}

let master = drawIcon(canvas: 1024)
let sizes = [16, 32, 64, 128, 256, 512, 1024]
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)
for size in sizes {
    try writePNG(master, pixels: size, to: outputDir.appendingPathComponent("icon_\(size).png"))
    print("wrote icon_\(size).png")
}

let contents = """
{
  "images" : [
    { "filename" : "icon_16.png",   "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
    { "filename" : "icon_32.png",   "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
    { "filename" : "icon_32.png",   "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
    { "filename" : "icon_64.png",   "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
    { "filename" : "icon_128.png",  "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
    { "filename" : "icon_256.png",  "idiom" : "mac", "scale" : "2x", "size" : "128x128" },
    { "filename" : "icon_256.png",  "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
    { "filename" : "icon_512.png",  "idiom" : "mac", "scale" : "2x", "size" : "256x256" },
    { "filename" : "icon_512.png",  "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
    { "filename" : "icon_1024.png", "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
"""
try contents.write(to: outputDir.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
print("wrote Contents.json")
