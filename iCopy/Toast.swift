//
//  Toast.swift
//  iCopy
//

import AppKit
import SwiftUI

nonisolated enum ToastAnchor {
    case menuBar
    /// Beside the pointer — used for queue progress, which happens while the
    /// user's attention is in another app's form field (§5.5.4).
    case cursor
}

/// Transient confirmation pill. Selecting a clip always produces visible
/// feedback, even when iCopy can't paste for you.
@MainActor
enum Toast {
    private static var panel: NSPanel?
    private static var dismissWork: DispatchWorkItem?
    private static weak var menuBarButton: NSStatusBarButton?

    static func attach(menuBarButton button: NSStatusBarButton?) {
        menuBarButton = button
    }

    static func show(
        _ text: String,
        systemImage: String = "checkmark.circle.fill",
        anchor: ToastAnchor = .menuBar,
        duration: TimeInterval = 1.9
    ) {
        dismissWork?.cancel()
        panel?.close()
        panel = nil

        let hosting = NSHostingView(rootView: ToastView(text: text, systemImage: systemImage))
        let size = hosting.fittingSize
        hosting.frame = NSRect(origin: .zero, size: size)

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = hosting
        panel.setFrameOrigin(origin(for: size, anchor: anchor))
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.16
            panel.animator().alphaValue = 1
        }

        Self.panel = panel
        let work = DispatchWorkItem { hide() }
        dismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    static func dismiss() {
        dismissWork?.cancel()
        hide()
    }

    private static func origin(for size: NSSize, anchor: ToastAnchor) -> NSPoint {
        switch anchor {
        case .menuBar:
            if let window = menuBarButton?.window {
                return NSPoint(
                    x: window.frame.midX - size.width / 2,
                    y: window.frame.minY - size.height - 6
                )
            }
            let screen = NSScreen.main ?? NSScreen.screens[0]
            return NSPoint(
                x: screen.visibleFrame.midX - size.width / 2,
                y: screen.visibleFrame.maxY - size.height - 12
            )
        case .cursor:
            let point = NSEvent.mouseLocation
            let screen = PanelPlacement.screen(containing: point)
            var x = point.x + 14
            var y = point.y - size.height - 14
            let frame = screen.visibleFrame
            x = min(max(x, frame.minX + 8), frame.maxX - size.width - 8)
            y = min(max(y, frame.minY + 8), frame.maxY - size.height - 8)
            return NSPoint(x: x, y: y)
        }
    }

    private static func hide() {
        guard let panel else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.28
            panel.animator().alphaValue = 0
        } completionHandler: {
            Task { @MainActor in
                panel.close()
                if Self.panel === panel { Self.panel = nil }
            }
        }
    }
}

private struct ToastView: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .glassEffect(.regular, in: .capsule)
            .padding(6)
    }
}
