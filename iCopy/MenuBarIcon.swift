//
//  MenuBarIcon.swift
//  iCopy
//

import AppKit

/// The menu bar mark: 写 drawn as a template image so macOS tints it like its
/// own icons (light, dark, vibrancy, and the pressed/inactive states). Drawn
/// from the system CJK face rather than the brush artwork — at 16 pt the brush
/// strokes turn to mud, while type keeps Apple's hairline weight.
@MainActor
enum MenuBarIcon {
    static func image(pointSize: CGFloat = 16) -> NSImage {
        let box = NSSize(width: pointSize + 2, height: pointSize + 2)
        let image = NSImage(size: box, flipped: false) { rect in
            let font = NSFont.systemFont(ofSize: pointSize, weight: .regular)
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: NSColor.black,
            ]
            let glyph = NSAttributedString(string: "写", attributes: attributes)
            let size = glyph.size()
            glyph.draw(at: NSPoint(
                x: rect.midX - size.width / 2,
                y: rect.midY - size.height / 2
            ))
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "iCopy"
        return image
    }
}
