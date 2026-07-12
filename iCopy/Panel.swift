//
//  Panel.swift
//  iCopy
//

import AppKit
import ApplicationServices

/// Borderless floating panel that can still take key events, so the search
/// field and ⏎/↑↓ work without the global event-monitor hacks.
final class HistoryPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

nonisolated enum PanelAnchor {
    /// Near the text caret in the focused app, falling back to the pointer.
    case caret
    /// Under the menu bar icon (screen coordinates of the status button).
    case statusItem(NSRect)
}

@MainActor
enum PanelPlacement {
    static let gap: CGFloat = 8

    /// Bottom-left origin for a panel of `size`, kept fully on the screen the
    /// user is actually looking at (§6.1: cursor-relative, not menu-bar-center).
    static func origin(for size: NSSize, anchor: PanelAnchor) -> NSPoint {
        switch anchor {
        case .statusItem(let buttonRect):
            let screen = screen(containing: NSPoint(x: buttonRect.midX, y: buttonRect.minY))
            var x = buttonRect.midX - size.width / 2
            var y = buttonRect.minY - size.height - gap
            clamp(&x, &y, size: size, on: screen)
            return NSPoint(x: x, y: y)

        case .caret:
            let point = CaretLocator.caretOrPointer()
            let screen = screen(containing: point)
            var x = point.x - 24
            // Prefer hanging below the caret like a completion popup; flip above
            // when there isn't room.
            var y = point.y - size.height - gap
            if y < screen.visibleFrame.minY {
                y = point.y + gap + CaretLocator.lineHeightGuess
            }
            clamp(&x, &y, size: size, on: screen)
            return NSPoint(x: x, y: y)
        }
    }

    private static func clamp(_ x: inout CGFloat, _ y: inout CGFloat, size: NSSize, on screen: NSScreen) {
        let frame = screen.visibleFrame
        x = min(max(x, frame.minX + gap), frame.maxX - size.width - gap)
        y = min(max(y, frame.minY + gap), frame.maxY - size.height - gap)
    }

    static func screen(containing point: NSPoint) -> NSScreen {
        NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) }
            ?? NSScreen.main
            ?? NSScreen.screens[0]
    }
}

/// Finds the caret of the focused text field through the Accessibility API,
/// falling back to the pointer when the app doesn't expose one (or we have no
/// Accessibility permission).
@MainActor
enum CaretLocator {
    static let lineHeightGuess: CGFloat = 20

    static func caretOrPointer() -> NSPoint {
        caretBottomLeft() ?? NSEvent.mouseLocation
    }

    private static func caretBottomLeft() -> NSPoint? {
        guard AXIsProcessTrusted() else { return nil }

        let system = AXUIElementCreateSystemWide()
        var focusedRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focusedRef) == .success,
              let focused = focusedRef, CFGetTypeID(focused) == AXUIElementGetTypeID() else { return nil }
        let element = unsafeBitCast(focused, to: AXUIElement.self)

        var rangeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeRef) == .success,
              let rangeValue = rangeRef, CFGetTypeID(rangeValue) == AXValueGetTypeID() else { return nil }

        var range = CFRange()
        guard AXValueGetValue(unsafeBitCast(rangeValue, to: AXValue.self), .cfRange, &range) else { return nil }

        var caretRange = CFRange(location: range.location, length: 0)
        guard let caretValue = AXValueCreate(.cfRange, &caretRange) else { return nil }

        var boundsRef: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXBoundsForRangeParameterizedAttribute as CFString,
            caretValue,
            &boundsRef
        ) == .success, let boundsValue = boundsRef, CFGetTypeID(boundsValue) == AXValueGetTypeID() else { return nil }

        var rect = CGRect.zero
        guard AXValueGetValue(unsafeBitCast(boundsValue, to: AXValue.self), .cgRect, &rect),
              rect.width.isFinite, rect.height.isFinite,
              !(rect.origin.x == 0 && rect.origin.y == 0) else { return nil }

        // AX rects use a top-left origin on the primary display; AppKit is bottom-left.
        guard let primary = NSScreen.screens.first else { return nil }
        let flippedY = primary.frame.maxY - (rect.origin.y + rect.height)
        return NSPoint(x: rect.origin.x, y: flippedY)
    }
}
