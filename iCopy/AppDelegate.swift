//
//  AppDelegate.swift
//  iCopy
//

import AppKit
import SwiftUI
import os.log

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private(set) var store: ClipboardStore!

    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var settingsWindow: NSWindow?
    private var previousApp: NSRunningApplication?
    private var promptedForAccessibility = false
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
                onCopy: { [weak self] item in self?.copyAndDismiss(item) },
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
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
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
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func closePopover() {
        popover.performClose(nil)
    }

    func copyAndDismiss(_ item: ClipboardItem) {
        store.copyToPasteboard(item)
        closePopover()

        let wantsPaste = UserDefaults.standard.bool(forKey: SettingsKeys.autoPaste)
        let trusted = AXIsProcessTrusted()
        let target = previousApp
        log.info("select: kind=\(item.kind.rawValue, privacy: .public) paste=\(wantsPaste) axTrusted=\(trusted) target=\(target?.bundleIdentifier ?? "none", privacy: .public)")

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
                log.info("synthesized ⌘V into \(target?.bundleIdentifier ?? "frontmost", privacy: .public)")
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
