//
//  Toast.swift
//  iCopy
//

import AppKit
import SwiftUI

/// Transient confirmation pill shown under the menu bar icon, so selecting a
/// clip always gives visible feedback even when iCopy can't paste for you.
@MainActor
enum Toast {
    private static var panel: NSPanel?
    private static var dismissWork: DispatchWorkItem?

    static func show(_ text: String, systemImage: String = "checkmark.circle.fill", near anchor: NSStatusBarButton?) {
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

        let origin: NSPoint
        if let anchorWindow = anchor?.window {
            origin = NSPoint(
                x: anchorWindow.frame.midX - size.width / 2,
                y: anchorWindow.frame.minY - size.height - 6
            )
        } else if let screen = NSScreen.main {
            origin = NSPoint(
                x: screen.visibleFrame.midX - size.width / 2,
                y: screen.visibleFrame.maxY - size.height - 12
            )
        } else {
            origin = .zero
        }
        panel.setFrameOrigin(origin)
        panel.alphaValue = 0
        panel.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            panel.animator().alphaValue = 1
        }

        Self.panel = panel
        let work = DispatchWorkItem { hide() }
        dismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.9, execute: work)
    }

    private static func hide() {
        guard let panel else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.3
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
