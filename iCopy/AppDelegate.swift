//
//  AppDelegate.swift
//  iCopy
//

import AppKit
import Combine
import QuartzCore
import SwiftUI
import os.log

/// Where a paste will land — drives the live format hint in the footer (§3.5D).
@MainActor
final class SessionContext: ObservableObject {
    @Published var destinationBundleID: String?
    @Published var destinationName: String?
    /// Bumped on every open so the reused panel resets its view state.
    @Published var presentationID = 0
    /// Esc closes the Quick Look panel first, the history panel second.
    @Published var isPreviewOpen = false
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private(set) var store: ClipboardStore!
    let sessionContext = SessionContext()
    let queue = PasteQueue()

    private var statusItem: NSStatusItem!
    private var panel: HistoryPanel!
    private var previewPanel: PreviewPanel!
    private var previewModel: PreviewModel!
    private var previewLoad: Task<Void, Never>?
    private var settingsWindow: NSWindow?
    private var previousApp: NSRunningApplication?
    private var promptedForAccessibility = false
    private var warnedVaultUnavailable = false
    private var secretClearWork: DispatchWorkItem?
    private var queueEscapeMonitors: [Any] = []
    private var keepingOpen = false
    private var isPositioningPanel = false
    /// Test-only: keeps the panel on screen while a script drives mouse events.
    var suppressAutoClose = false
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "iCopy", category: "app")

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: SettingsKeys.defaults)

        store = ClipboardStore()
        store.onQueueCapture = { [weak self] id in
            self?.enqueueCaptured(id)
        }

        buildStatusItem()
        // The preview panel first: building the history panel lays out its
        // SwiftUI content, which immediately reports its initial selection.
        buildPreviewPanel()
        buildPanel()

        HotKeyCenter.shared.onAction = { [weak self] action in
            self?.handle(action)
        }
        if UserDefaults.standard.bool(forKey: SettingsKeys.hotkeyEnabled) {
            HotKeyCenter.shared.register()
            log.info("hotkeys registered=\(HotKeyCenter.shared.isRegistered)")
        }

        NotificationCenter.default.addObserver(
            forName: .iCopyVaultUnavailable, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.warnedVaultUnavailable else { return }
                self.warnedVaultUnavailable = true
                Toast.show("Secret skipped — vault unavailable", systemImage: "exclamationmark.triangle.fill")
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.keepingOpen, !self.suppressAutoClose else { return }
                self.closePanel()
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

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = MenuBarIcon.image()
            button.image?.isTemplate = true
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }
        Toast.attach(menuBarButton: statusItem.button)
    }

    /// The panel and its SwiftUI content are built once at launch, so opening is
    /// just positioning plus ordering front (§6.2: warm open under 100 ms).
    private func buildPanel() {
        let content = HistoryView(
            store: store,
            context: sessionContext,
            queue: queue,
            onCopy: { [weak self] item, force, keepOpen in
                self?.paste(item, force: force, keepOpen: keepOpen)
            },
            onQueue: { [weak self] item in
                self?.queueFromPanel(item)
            },
            onPreview: { [weak self] item in
                self?.togglePreview(for: item)
            },
            onSelectionChange: { [weak self] item in
                self?.previewSelectionChanged(to: item)
            },
            onDismiss: { [weak self] in self?.closePanel() },
            onOpenSettings: { [weak self] in self?.openSettings() }
        )

        panel = HistoryPanel(
            contentRect: NSRect(x: 0, y: 0, width: 384, height: 520),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .utilityWindow
        panel.isMovableByWindowBackground = true
        panel.delegate = self

        // A real vibrancy view behind the content: SwiftUI's materials have no
        // backdrop to sample in a borderless window and fall back to a light
        // approximation, which is why the panel looked light in Dark Mode.
        let effect = NSVisualEffectView()
        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .followsWindowActiveState
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 14
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true

        let hosting = NSHostingView(rootView: content)
        hosting.translatesAutoresizingMaskIntoConstraints = false
        effect.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: effect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])

        panel.contentView = effect
        // Force the first layout now so the initial open isn't paying for it.
        effect.layoutSubtreeIfNeeded()
    }

    // MARK: - Hotkeys

    private func handle(_ action: HotKeyAction) {
        switch action {
        case .openHistory:
            log.info("hotkey ⌘⇧V")
            togglePanel(anchor: .caret)
        case .queueCopy:
            log.info("hotkey ⌘⇧C")
            queueCopyFromFrontmostApp()
        case .pasteNext:
            log.info("hotkey ⌘⌥V")
            pasteNextFromQueue()
        }
    }

    // MARK: - Status item

    @objc private func statusItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else if let button = statusItem.button, let window = button.window {
            togglePanel(anchor: .statusItem(window.convertToScreen(button.frame)))
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()

        let openItem = NSMenuItem(title: "Open iCopy", action: #selector(menuOpen), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())

        if queue.isActive {
            let queueItem = NSMenuItem(
                title: "Clear Paste Queue (\(queue.nextNumber)/\(queue.total))",
                action: #selector(menuClearQueue),
                keyEquivalent: ""
            )
            queueItem.target = self
            menu.addItem(queueItem)
        }

        let pauseItem = NSMenuItem(
            title: store.isPaused ? "Resume Capturing" : "Pause Capturing",
            action: #selector(menuTogglePause),
            keyEquivalent: ""
        )
        pauseItem.target = self
        menu.addItem(pauseItem)

        if UserDefaults.standard.array(forKey: SettingsKeys.panelOrigin) != nil {
            let resetItem = NSMenuItem(title: "Reset Panel Position", action: #selector(menuResetPosition), keyEquivalent: "")
            resetItem.target = self
            menu.addItem(resetItem)
        }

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
        guard let button = statusItem.button, let window = button.window else { return }
        if !panel.isVisible {
            showPanel(anchor: .statusItem(window.convertToScreen(button.frame)))
        }
    }

    @objc private func menuTogglePause() {
        store.setPaused(!store.isPaused)
        statusItem.button?.appearsDisabled = store.isPaused
    }

    @objc private func menuClearQueue() {
        clearQueue(announce: true)
    }

    @objc private func menuOpenSettings() {
        openSettings()
    }

    private func openSettings() {
        closePanel()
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

    // MARK: - Panel

    func togglePanel(anchor: PanelAnchor) {
        panel.isVisible ? closePanel() : showPanel(anchor: anchor)
    }

    func showPanel(anchor: PanelAnchor) {
        let start = CACurrentMediaTime()

        let frontmost = NSWorkspace.shared.frontmostApplication
        if frontmost?.bundleIdentifier != Bundle.main.bundleIdentifier {
            previousApp = frontmost
        }
        sessionContext.destinationBundleID = previousApp?.bundleIdentifier
        sessionContext.destinationName = previousApp?.localizedName
        sessionContext.presentationID &+= 1

        // Once the user drags the panel somewhere, that's where it belongs.
        let origin = savedOrigin() ?? PanelPlacement.origin(for: panel.frame.size, anchor: anchor)
        isPositioningPanel = true
        panel.setFrameOrigin(origin)
        isPositioningPanel = false

        NSApp.activate()
        panel.makeKeyAndOrderFront(nil)

        let ordered = (CACurrentMediaTime() - start) * 1000
        DispatchQueue.main.async { [log] in
            let visible = (CACurrentMediaTime() - start) * 1000
            log.info("open latency: order=\(ordered, format: .fixed(precision: 1))ms firstFrame=\(visible, format: .fixed(precision: 1))ms")
            TestHooksBridge.record(openLatencyMS: visible)
        }
    }

    func closePanel() {
        guard panel.isVisible else { return }
        closePreview()
        panel.orderOut(nil)
    }

    var isPreviewVisible: Bool { previewPanel?.isVisible ?? false }
    var previewContentView: NSView? { previewPanel?.contentView }
    var previewedItemDescription: String? {
        guard isPreviewVisible, let item = previewModel.item else { return nil }
        return "\(item.kind.rawValue):\(item.previewText.prefix(40))"
    }

    // MARK: - Quick Look (§6.3: Space previews, Esc always wins)

    private func buildPreviewPanel() {
        previewModel = PreviewModel(storage: store.storage)

        previewPanel = PreviewPanel(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 480),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        previewPanel.isFloatingPanel = true
        previewPanel.level = .floating
        previewPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        previewPanel.backgroundColor = .clear
        previewPanel.isOpaque = false
        previewPanel.hasShadow = true
        previewPanel.hidesOnDeactivate = false
        previewPanel.animationBehavior = .utilityWindow

        let effect = NSVisualEffectView()
        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .followsWindowActiveState
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 14
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true

        let hosting = NSHostingView(rootView: ClipPreviewView(model: previewModel))
        hosting.translatesAutoresizingMaskIntoConstraints = false
        effect.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: effect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])
        previewPanel.contentView = effect
        effect.layoutSubtreeIfNeeded()
    }

    func togglePreview(for item: ClipboardItem?) {
        if previewPanel.isVisible {
            closePreview()
        } else if let item {
            showPreview(item)
        }
    }

    private func showPreview(_ item: ClipboardItem) {
        let start = CACurrentMediaTime()
        loadPreview(item)

        // Sits beside the history panel, clamped to the same screen.
        let panelFrame = panel.frame
        let screen = PanelPlacement.screen(containing: NSPoint(x: panelFrame.midX, y: panelFrame.midY))
        let size = previewPanel.frame.size
        var x = panelFrame.maxX + 10
        if x + size.width > screen.visibleFrame.maxX - 8 {
            x = panelFrame.minX - size.width - 10
        }
        x = max(x, screen.visibleFrame.minX + 8)
        let y = min(
            max(panelFrame.midY - size.height / 2, screen.visibleFrame.minY + 8),
            screen.visibleFrame.maxY - size.height - 8
        )
        previewPanel.setFrameOrigin(NSPoint(x: x, y: y))
        previewPanel.orderFront(nil)
        sessionContext.isPreviewOpen = true
        // The history panel keeps focus, so ↑↓ / Space / Esc keep working.
        panel.makeKeyAndOrderFront(nil)

        DispatchQueue.main.async { [log] in
            let elapsed = (CACurrentMediaTime() - start) * 1000
            log.info("preview open: \(elapsed, format: .fixed(precision: 1))ms")
            TestHooksBridge.record(previewLatencyMS: elapsed)
        }
    }

    func closePreview() {
        previewLoad?.cancel()
        previewPanel?.orderOut(nil)
        previewModel?.revealedSecret = nil
        sessionContext.isPreviewOpen = false
    }

    /// Arrow keys move the list; the open preview follows, exactly like Finder.
    private func previewSelectionChanged(to item: ClipboardItem?) {
        guard let previewPanel, previewPanel.isVisible else { return }
        guard let item else {
            closePreview()
            return
        }
        loadPreview(item)
    }

    private func loadPreview(_ item: ClipboardItem) {
        guard let previewModel else { return }
        previewLoad?.cancel()
        previewModel.item = item
        previewModel.revealedSecret = nil
        previewModel.truncatedFrom = nil

        guard !item.secret, !item.stub, item.kind == .text || item.kind == .link else {
            previewModel.rendered = RenderedText(value: NSAttributedString())
            previewModel.isLoading = false
            return
        }

        // Show something instantly — a short, unhighlighted slice — then swap in
        // the full, highlighted text once it's built off the main thread. Doing
        // that work up front is what pushed the open past its 100 ms budget.
        let head = String(item.text.prefix(2_000))
        previewModel.rendered = RenderedText(value: SyntaxHighlighter.attributed(head, isCode: false))
        previewModel.isLoading = true

        previewLoad = Task { [weak self] in
            guard let self else { return }
            let loaded = await self.store.fullText(for: item)
            let isCode = item.codeLike
            let rendered = await Task.detached(priority: .userInitiated) {
                RenderedText(value: SyntaxHighlighter.attributed(loaded.text, isCode: isCode))
            }.value
            guard !Task.isCancelled, self.previewModel.item?.id == item.id else { return }
            self.previewModel.rendered = rendered
            self.previewModel.truncatedFrom = loaded.truncatedFrom
            self.previewModel.isLoading = false
        }
    }

    // MARK: - Panel position memory

    private func savedOrigin() -> NSPoint? {
        guard let pair = UserDefaults.standard.array(forKey: SettingsKeys.panelOrigin) as? [Double],
              pair.count == 2 else { return nil }
        let point = NSPoint(x: pair[0], y: pair[1])
        // Ignore a stale position from a display that's no longer attached.
        let size = panel.frame.size
        let fits = NSScreen.screens.contains { screen in
            screen.visibleFrame.intersects(NSRect(origin: point, size: size))
        }
        return fits ? point : nil
    }

    func windowDidMove(_ notification: Notification) {
        guard !isPositioningPanel, (notification.object as? NSWindow) === panel else { return }
        let origin = panel.frame.origin
        UserDefaults.standard.set([Double(origin.x), Double(origin.y)], forKey: SettingsKeys.panelOrigin)
    }

    @objc private func menuResetPosition() {
        UserDefaults.standard.removeObject(forKey: SettingsKeys.panelOrigin)
        if panel.isVisible, let button = statusItem.button, let window = button.window {
            isPositioningPanel = true
            panel.setFrameOrigin(PanelPlacement.origin(
                for: panel.frame.size,
                anchor: .statusItem(window.convertToScreen(button.frame))
            ))
            isPositioningPanel = false
        }
        Toast.show("Panel position reset", systemImage: "arrow.counterclockwise")
    }

    var isPanelVisible: Bool { panel.isVisible }
    var panelContentView: NSView? { panel.contentView }

    // MARK: - Paste

    func paste(_ item: ClipboardItem, force: PasteForce = .none, keepOpen: Bool = false) {
        if item.stub {
            let size = item.byteCount.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) } ?? ""
            Toast.show("\(size) clip wasn't stored — copy it again", systemImage: "exclamationmark.triangle.fill")
            return
        }

        keepingOpen = keepOpen
        if !keepOpen { closePanel() }

        if item.secret {
            pasteSecret(item, keepOpen: keepOpen)
            return
        }

        let dest = previousApp?.bundleIdentifier
        let format = PasteEngine.choose(item: item, destBundleID: dest, force: force)
        guard store.pasteboardWrite(item, format: format) else { return }
        log.info("paste kind=\(item.kind.rawValue, privacy: .public) format=\(format.rawValue, privacy: .public) dest=\(dest ?? "none", privacy: .public) keepOpen=\(keepOpen)")

        if force != .none, PasteEngine.recordForce(format, dest: dest) {
            let name = previousApp?.localizedName ?? "that app"
            Toast.show("\(name) will always get \(format.rawValue)", systemImage: "wand.and.stars")
        }

        deliverPaste(describing: item.kind.rawValue, keepOpen: keepOpen)
    }

    private func pasteSecret(_ item: ClipboardItem, keepOpen: Bool) {
        guard let account = item.keychainAccount else { return }
        let keychain = store.keychain
        let reason = "paste \(item.text)"
        Task.detached(priority: .userInitiated) { [weak self] in
            let payload = keychain.read(account: account, reason: reason)
            await MainActor.run { [weak self] in
                guard let self else { return }
                guard let payload else {
                    Toast.show("Authentication canceled", systemImage: "lock.fill")
                    return
                }
                self.store.writeSecretPayload(payload, for: item)
                self.scheduleSecretClear()
                self.deliverPaste(describing: "secret", keepOpen: keepOpen)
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
                Toast.show("Clipboard cleared", systemImage: "lock.fill")
                self.log.info("secret clipboard auto-cleared")
            }
        }
        secretClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + Limits.secretClipboardClear, execute: work)
    }

    private func deliverPaste(describing what: String, keepOpen: Bool) {
        let wantsPaste = UserDefaults.standard.bool(forKey: SettingsKeys.autoPaste)
        let trusted = AXIsProcessTrusted()

        guard wantsPaste else {
            Toast.show("Copied — press ⌘V to paste")
            finishKeepOpen(keepOpen)
            return
        }
        guard trusted else {
            Toast.show("Copied — press ⌘V to paste")
            requestAccessibility()
            finishKeepOpen(keepOpen)
            return
        }

        let target = previousApp
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self, log] in
            target?.activate()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                Self.postKey(virtualKey: 9, flags: .maskCommand) // ⌘V
                log.info("synthesized ⌘V (\(what, privacy: .public)) into \(target?.bundleIdentifier ?? "frontmost", privacy: .public)")
                self?.finishKeepOpen(keepOpen)
            }
        }
    }

    /// Multi-paste (§6.1): the panel stays up and takes focus back so the next
    /// item is one ↑↓ + ⏎ away, without reopening the history.
    private func finishKeepOpen(_ keepOpen: Bool) {
        guard keepOpen else {
            keepingOpen = false
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
            guard let self else { return }
            NSApp.activate()
            self.panel.makeKeyAndOrderFront(nil)
            self.keepingOpen = false
        }
    }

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

    static func postKey(virtualKey: CGKeyCode, flags: CGEventFlags) {
        let source = CGEventSource(stateID: .combinedSessionState)
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: true)
        keyDown?.flags = flags
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: false)
        keyUp?.flags = flags
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }

    // MARK: - Queue (§5.5 Mode A)

    /// ⌘⇧C: copy the current selection *and* append it to the paste queue.
    func queueCopyFromFrontmostApp() {
        guard AXIsProcessTrusted() else {
            Toast.show("Queue needs Accessibility access", systemImage: "exclamationmark.triangle.fill", anchor: .cursor)
            requestAccessibility()
            return
        }
        store.armQueueCapture()
        Self.postKey(virtualKey: 8, flags: .maskCommand) // ⌘C
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            guard let self, self.store.disarmQueueCaptureIfPending() else { return }
            Toast.show("Nothing to queue", systemImage: "exclamationmark.circle", anchor: .cursor)
        }
    }

    private func enqueueCaptured(_ id: UUID) {
        queue.enqueue(id)
        armQueueEscape()
        Toast.show("Queued \(queue.total) · ⌘⌥V pastes in order", systemImage: "list.number", anchor: .cursor)
    }

    private func queueFromPanel(_ item: ClipboardItem) {
        queue.enqueue(item.id)
        armQueueEscape()
        Toast.show("Queued \(queue.total)", systemImage: "list.number")
    }

    /// ⌘⌥V: paste the next queued clip into whatever is frontmost — no history
    /// window, no ⌘V hijack.
    func pasteNextFromQueue() {
        guard queue.isActive else {
            Toast.show("Queue is empty", systemImage: "list.number", anchor: .cursor, duration: 1.2)
            return
        }
        guard let id = queue.peek() else { return }
        guard let item = store.items.first(where: { $0.id == id }) else {
            queue.drop(id)
            pasteNextFromQueue()
            return
        }

        let number = queue.nextNumber
        let total = queue.total
        let dest = NSWorkspace.shared.frontmostApplication?.bundleIdentifier

        if item.secret {
            guard let account = item.keychainAccount else { return }
            let keychain = store.keychain
            Task.detached(priority: .userInitiated) { [weak self] in
                let payload = keychain.read(account: account, reason: "paste queued secret")
                await MainActor.run { [weak self] in
                    guard let self, let payload else { return }
                    self.store.writeSecretPayload(payload, for: item)
                    self.scheduleSecretClear()
                    self.advanceQueue(number: number, total: total)
                }
            }
            return
        }

        let format = PasteEngine.choose(item: item, destBundleID: dest, force: .none)
        guard store.pasteboardWrite(item, format: format) else { return }
        advanceQueue(number: number, total: total)
    }

    private func advanceQueue(number: Int, total: Int) {
        guard AXIsProcessTrusted() else {
            Toast.show("Copied — press ⌘V (\(number)/\(total))", anchor: .cursor)
            queue.advance()
            finishQueueIfDone()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            Self.postKey(virtualKey: 9, flags: .maskCommand) // ⌘V
            guard let self else { return }
            self.queue.advance()
            if self.queue.isActive {
                Toast.show("\(number) / \(total) · Esc to cancel", systemImage: "list.number", anchor: .cursor, duration: 1.4)
            }
            self.finishQueueIfDone()
        }
    }

    private func finishQueueIfDone() {
        guard !queue.isActive else { return }
        let total = queue.total
        Toast.show("Queue finished (\(total))", systemImage: "checkmark.circle.fill", anchor: .cursor, duration: 1.4)
        disarmQueueEscape()
    }

    func clearQueue(announce: Bool) {
        queue.clear()
        disarmQueueEscape()
        if announce {
            Toast.show("Queue canceled", systemImage: "xmark.circle", anchor: .cursor, duration: 1.2)
        }
    }

    /// Esc cancels the queue from anywhere (§5.6) — monitored only while a queue
    /// is live, and never consumed, so Esc keeps working in the focused app.
    private func armQueueEscape() {
        guard queueEscapeMonitors.isEmpty else { return }
        let global = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return }
            MainActor.assumeIsolated {
                self?.clearQueue(announce: true)
            }
        }
        let local = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard event.keyCode == 53 else { return event }
            MainActor.assumeIsolated {
                guard let self, !self.panel.isVisible else { return }
                self.clearQueue(announce: true)
            }
            return event
        }
        queueEscapeMonitors = [global, local].compactMap { $0 }
    }

    private func disarmQueueEscape() {
        for monitor in queueEscapeMonitors {
            NSEvent.removeMonitor(monitor)
        }
        queueEscapeMonitors.removeAll()
    }
}

/// Lets the app record diagnostics that the test harness reads, without the
/// release path knowing anything about tests.
@MainActor
enum TestHooksBridge {
    static var enabled = CommandLine.arguments.contains("--test-hooks")
    static var lastOpenLatencyMS: Double = 0
    static var lastPreviewLatencyMS: Double = 0

    static func record(openLatencyMS: Double) {
        guard enabled else { return }
        lastOpenLatencyMS = openLatencyMS
    }

    static func record(previewLatencyMS: Double) {
        guard enabled else { return }
        lastPreviewLatencyMS = previewLatencyMS
    }
}
