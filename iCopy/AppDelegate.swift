//
//  AppDelegate.swift
//  iCopy
//

import AppKit
import Combine
import SwiftUI
import os.log

/// Where a paste will land — drives the live format hint in the footer (§3.5D).
@MainActor
final class SessionContext: ObservableObject {
    @Published var destinationBundleID: String?
    @Published var destinationName: String?
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private(set) var store: ClipboardStore!
    let sessionContext = SessionContext()

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var previousApp: NSRunningApplication?
    private var promptedForAccessibility = false
    private var warnedVaultUnavailable = false
    private var secretClearWork: DispatchWorkItem?
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "iCopy", category: "app")

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: SettingsKeys.defaults)

        store = ClipboardStore()

        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 384, height: 524)
        popover.contentViewController = NSHostingController(
            rootView: HistoryView(
                store: store,
                context: sessionContext,
                onCopy: { [weak self] item, force in self?.copyAndDismiss(item, force: force) },
                onDismiss: { [weak self] in self?.closePopover() },
                onOpenSettings: { [weak self] in self?.openSettings() }
            )
        )

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "clipboard", accessibilityDescription: "iCopy")
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }

        HotKeyCenter.shared.onHotKey = { [weak self] in
            self?.log.info("hotkey ⌘⇧V fired")
            self?.togglePopover()
        }
        if UserDefaults.standard.bool(forKey: SettingsKeys.hotkeyEnabled) {
            HotKeyCenter.shared.register()
            log.info("hotkey registered=\(HotKeyCenter.shared.isRegistered)")
        }

        NotificationCenter.default.addObserver(
            forName: .iCopyVaultUnavailable, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.warnedVaultUnavailable else { return }
                self.warnedVaultUnavailable = true
                Toast.show(
                    "Secret skipped — vault unavailable",
                    systemImage: "exclamationmark.triangle.fill",
                    near: self.statusItem.button
                )
            }
        }

        if CommandLine.arguments.contains("--test-hooks") {
            installTestHooks()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.flushSave()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Status item

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        let openItem = NSMenuItem(title: "Open iCopy", action: #selector(menuOpen), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())

        let pauseItem = NSMenuItem(
            title: store.isPaused ? "Resume Capturing" : "Pause Capturing",
            action: #selector(menuTogglePause),
            keyEquivalent: ""
        )
        pauseItem.target = self
        menu.addItem(pauseItem)

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(menuOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit iCopy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuOpen() {
        if !popover.isShown { togglePopover() }
    }

    @objc private func menuTogglePause() {
        store.setPaused(!store.isPaused)
        statusItem.button?.appearsDisabled = store.isPaused
    }

    @objc private func menuOpenSettings() {
        openSettings()
    }

    private func openSettings() {
        closePopover()
        NSApp.activate()
        if let window = settingsWindow {
            window.makeKeyAndOrderFront(nil)
            return
        }
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(store: store)))
        window.title = "iCopy Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
    }

    // MARK: - Popover

    func togglePopover() {
        if popover.isShown {
            closePopover()
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem.button else { return }
        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }
        sessionContext.destinationBundleID = previousApp?.bundleIdentifier
        sessionContext.destinationName = previousApp?.localizedName
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func closePopover() {
        popover.performClose(nil)
    }

    func copyAndDismiss(_ item: ClipboardItem, force: PasteForce = .none) {
        if item.stub {
            let size = item.byteCount.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) } ?? ""
            Toast.show("\(size) clip wasn't stored — copy it again", systemImage: "exclamationmark.triangle.fill", near: statusItem.button)
            return
        }

        closePopover()

        if item.secret {
            pasteSecret(item)
            return
        }

        let dest = previousApp?.bundleIdentifier
        let format = PasteEngine.choose(item: item, destBundleID: dest, force: force)
        guard store.pasteboardWrite(item, format: format) else { return }
        log.info("select: kind=\(item.kind.rawValue, privacy: .public) format=\(format.rawValue, privacy: .public) force=\(String(describing: force), privacy: .public) dest=\(dest ?? "none", privacy: .public)")

        if force != .none, PasteEngine.recordForce(format, dest: dest) {
            let name = previousApp?.localizedName ?? "that app"
            Toast.show("\(name) will always get \(format.rawValue) — change in Settings", systemImage: "wand.and.stars", near: statusItem.button)
        }

        finishPaste(describing: item.kind.rawValue)
    }

    private func pasteSecret(_ item: ClipboardItem) {
        guard let account = item.keychainAccount else { return }
        let keychain = store.keychain
        let reason = "paste \(item.text)"
        Task.detached(priority: .userInitiated) { [weak self] in
            let payload = keychain.read(account: account, reason: reason)
            await MainActor.run { [weak self] in
                guard let self else { return }
                guard let payload else {
                    Toast.show("Authentication canceled — nothing pasted", systemImage: "lock.fill", near: self.statusItem.button)
                    return
                }
                self.store.writeSecretPayload(payload, for: item)
                self.scheduleSecretClear()
                self.finishPaste(describing: "secret")
            }
        }
    }

    /// §2.5D: clear the pasteboard after a secret paste if it's still our content.
    private func scheduleSecretClear() {
        secretClearWork?.cancel()
        let expected = store.lastWriteChangeCount
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.store.clearPasteboardIfUnchanged(expectedChangeCount: expected) {
                Toast.show("Clipboard cleared", systemImage: "lock.fill", near: self.statusItem.button)
                self.log.info("secret clipboard auto-cleared")
            }
        }
        secretClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Limits.secretClipboardClear, execute: work)
    }

    private func finishPaste(describing what: String) {
        let wantsPaste = UserDefaults.standard.bool(forKey: SettingsKeys.autoPaste)
        let trusted = AXIsProcessTrusted()
        let target = previousApp

        guard wantsPaste else {
            Toast.show("Copied — press ⌘V to paste", near: statusItem.button)
            return
        }
        guard trusted else {
            Toast.show("Copied — press ⌘V to paste", near: statusItem.button)
            requestAccessibility()
            return
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [log] in
            target?.activate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                Self.postCommandV()
                log.info("synthesized ⌘V (\(what, privacy: .public)) into \(target?.bundleIdentifier ?? "frontmost", privacy: .public)")
            }
        }
    }

    /// One system prompt per session; the alert offers the System Settings pane,
    /// and we deep-link there as well so the checkbox is one click away.
    private func requestAccessibility() {
        guard !promptedForAccessibility else { return }
        promptedForAccessibility = true
        log.info("requesting Accessibility for paste")
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private static func postCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true)
        keyDown?.flags = .maskCommand
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false)
        keyUp?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
