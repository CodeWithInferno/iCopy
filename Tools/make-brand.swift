// Derives brand assets from assets/logo.png (写 brush mark, ink in alpha):
//   assets/logo-dark.png        white-ink variant for dark backgrounds
//   assets/social-preview.png   1280×640 GitHub social preview
//   AppIcon.appiconset PNGs     写 on a paper squircle tile
// Usage: swift Tools/make-brand.swift

import AppKit

let repo = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let assets = repo.appendingPathComponent("assets")
let iconset = repo.appendingPathComponent("iCopy/Assets.xcassets/AppIcon.appiconset")

guard let rawLogo = NSImage(contentsOf: assets.appendingPathComponent("logo.png")) else {
    fatalError("assets/logo.png missing")
}

/// The shipped logo.png keeps its paper background at high alpha, so derive a
/// clean mark: alpha from darkness (ink density), constant ink color. This is
/// what makes tinting and composition on any background work.
func extractInkMark(from source: NSImage, ink: (CGFloat, CGFloat, CGFloat)) -> NSImage {
    let side = 1024
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor.white.setFill()
    NSRect(x: 0, y: 0, width: side, height: side).fill()
    source.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
    NSGraphicsContext.restoreGraphicsState()

    let out = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    let paperFloor: CGFloat = 0.86
    for y in 0..<side {
        for x in 0..<side {
            guard let c = rep.colorAt(x: x, y: y) else { continue }
            let lum = (c.redComponent + c.greenComponent + c.blueComponent) / 3
            let alpha = max(0, min(1, (paperFloor - lum) / paperFloor))
            out.setColor(NSColor(calibratedRed: ink.0, green: ink.1, blue: ink.2, alpha: alpha), atX: x, y: y)
        }
    }
    let image = NSImage(size: NSSize(width: side, height: side))
    image.addRepresentation(out)
    return image
}

let logo = extractInkMark(from: rawLogo, ink: (0.067, 0.067, 0.067))

func pngData(of image: NSImage, pixels: Int, height: Int? = nil) -> Data {
    let h = height ?? pixels
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: h,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixels, height: h)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: h))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

func tinted(_ image: NSImage, _ color: NSColor) -> NSImage {
    let out = NSImage(size: image.size)
    out.lockFocus()
    image.draw(in: NSRect(origin: .zero, size: image.size))
    color.set()
    NSRect(origin: .zero, size: image.size).fill(using: .sourceIn)
    out.unlockFocus()
    return out
}

// 1. Dark-mode (white ink) variant.
let white = tinted(logo, .white)
try! pngData(of: white, pixels: 1024).write(to: assets.appendingPathComponent("logo-dark.png"))
print("wrote logo-dark.png")

// 2. App icon: 写 on a paper squircle.
func drawIcon(canvas: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: canvas, height: canvas))
    image.lockFocus()
    let s = canvas / 1024.0

    let plateRect = NSRect(x: 100 * s, y: 100 * s, width: 824 * s, height: 824 * s)
    let plate = NSBezierPath(roundedRect: plateRect, xRadius: 186 * s, yRadius: 186 * s)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowOffset = NSSize(width: 0, height: -10 * s)
    shadow.shadowBlurRadius = 20 * s
    shadow.set()
    NSColor(calibratedRed: 0.960, green: 0.953, blue: 0.937, alpha: 1).setFill()
    plate.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    plate.addClip()
    NSGradient(colors: [
        NSColor(calibratedRed: 0.973, green: 0.967, blue: 0.953, alpha: 1),
        NSColor(calibratedRed: 0.937, green: 0.929, blue: 0.906, alpha: 1),
    ])?.draw(in: plateRect, angle: -90)
    NSColor.black.withAlphaComponent(0.05).setStroke()
    let inner = NSBezierPath(roundedRect: plateRect.insetBy(dx: 2 * s, dy: 2 * s), xRadius: 184 * s, yRadius: 184 * s)
    inner.lineWidth = 3 * s
    inner.stroke()
    NSGraphicsContext.restoreGraphicsState()

    let glyphSide = 620 * s
    let glyphRect = NSRect(
        x: (canvas - glyphSide) / 2,
        y: (canvas - glyphSide) / 2,
        width: glyphSide,
        height: glyphSide
    )
    logo.draw(in: glyphRect, from: .zero, operation: .sourceOver, fraction: 1.0)

    image.unlockFocus()
    return image
}

let master = drawIcon(canvas: 1024)
for size in [16, 32, 64, 128, 256, 512, 1024] {
    try! pngData(of: master, pixels: size).write(to: iconset.appendingPathComponent("icon_\(size).png"))
}
print("wrote AppIcon pngs")

// 3. Social preview (1280×640).
let social = NSImage(size: NSSize(width: 1280, height: 640))
social.lockFocus()
NSColor(calibratedRed: 0.960, green: 0.953, blue: 0.937, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: 1280, height: 640).fill()
NSGradient(colors: [
    NSColor(calibratedRed: 0.973, green: 0.967, blue: 0.953, alpha: 1),
    NSColor(calibratedRed: 0.929, green: 0.922, blue: 0.898, alpha: 1),
])?.draw(in: NSRect(x: 0, y: 0, width: 1280, height: 640), angle: -90)

logo.draw(in: NSRect(x: 128, y: 140, width: 360, height: 360), from: .zero, operation: .sourceOver, fraction: 1.0)

let ink = NSColor(calibratedRed: 0.067, green: 0.067, blue: 0.067, alpha: 1)
let title = NSAttributedString(string: "iCopy", attributes: [
    .font: NSFont.systemFont(ofSize: 132, weight: .bold),
    .foregroundColor: ink,
])
title.draw(at: NSPoint(x: 560, y: 320))
let tagline = NSAttributedString(string: "Every copy. One shortcut away.", attributes: [
    .font: NSFont.systemFont(ofSize: 40, weight: .medium),
    .foregroundColor: ink.withAlphaComponent(0.55),
])
tagline.draw(at: NSPoint(x: 564, y: 258))
let sub = NSAttributedString(string: "Liquid Glass clipboard history for macOS", attributes: [
    .font: NSFont.systemFont(ofSize: 30, weight: .regular),
    .foregroundColor: ink.withAlphaComponent(0.38),
])
sub.draw(at: NSPoint(x: 564, y: 206))
social.unlockFocus()
try! pngData(of: social, pixels: 1280, height: 640).write(to: assets.appendingPathComponent("social-preview.png"))
print("wrote social-preview.png")
