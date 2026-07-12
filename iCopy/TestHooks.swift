//
//  TestHooks.swift
//  iCopy
//

import AppKit
import SwiftUI

/// Distributed-notification hooks for end-to-end testing and demo staging.
/// Only installed when the app is launched with `--test-hooks`; inert otherwise.
extension AppDelegate {
    func installTestHooks() {
        let center = DistributedNotificationCenter.default()
        let prefix = "com.pratham.iCopy.test."

        func observe(_ name: String, _ handler: @escaping @MainActor (String) -> Void) {
            center.addObserver(forName: .init(prefix + name), object: nil, queue: .main) { note in
                let object = note.object as? String ?? ""
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { handler(object) }
                }
            }
        }

        observe("toggle") { [weak self] _ in
            self?.togglePanel(anchor: .caret)
        }

        observe("open-menubar") { [weak self] _ in
            self?.showPanel(anchor: .caret)
        }

        observe("copy") { [weak self] object in
            guard let self, let index = Int(object), self.store.items.indices.contains(index) else { return }
            let item = self.store.items[index]
            self.store.pasteboardWrite(item, format: PasteEngine.choose(item: item, destBundleID: nil, force: .none))
        }

        // Exercises the real row-click path: "<index>", optionally "<index> plain|rich|keepopen".
        observe("paste") { [weak self] object in
            guard let self else { return }
            let parts = object.split(separator: " ").map(String.init)
            guard let first = parts.first, let index = Int(first),
                  self.store.items.indices.contains(index) else { return }
            let force: PasteForce = parts.contains("plain") ? .plain : parts.contains("rich") ? .rich : .none
            self.paste(self.store.items[index], force: force, keepOpen: parts.contains("keepopen"))
        }

        observe("decide") { [weak self] object in
            guard let self else { return }
            let parts = object.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, let index = Int(parts[0]),
                  self.store.items.indices.contains(index) else { return }
            let format = PasteEngine.choose(item: self.store.items[index], destBundleID: parts[1], force: .none)
            Self.appendTestResult(["decide": "\(parts[1])=\(format.rawValue)"])
        }

        observe("classify") { object in
            let parts = object.split(separator: "|", maxSplits: 2).map(String.init)
            guard parts.count == 3 else { return }
            let level = SecretDetection(rawValue: parts[2]) ?? .normal
            let result = SecretClassifier.classify(
                text: parts[0],
                sourceBundleID: parts[1].isEmpty ? nil : parts[1],
                level: level
            )
            Self.appendTestResult(["classify": result.map { "\($0.label)|soft=\($0.isSoft)" } ?? "none"])
        }

        observe("aclcheck") { [weak self] object in
            guard let self, let index = Int(object), self.store.items.indices.contains(index),
                  let account = self.store.items[index].keychainAccount else {
                Self.appendTestResult(["aclcheck": "no-account"])
                return
            }
            let keychain = self.store.keychain
            Task.detached {
                let gated = keychain.requiresUserPresence(account: account)
                Self.appendTestResult(["aclcheck": gated ? "user-presence-required" : "NOT-GATED"])
            }
        }

        observe("keychain") { [weak self] _ in
            guard let keychain = self?.store.keychain else { return }
            Task.detached {
                Self.appendTestResult([
                    "keychain": keychain.selfTest(),
                    "vaultAvailable": String(keychain.isVaultAvailable),
                ])
            }
        }

        observe("marksecret") { [weak self] object in
            guard let self, let index = Int(object), self.store.items.indices.contains(index) else { return }
            self.store.markSecret(self.store.items[index])
        }

        observe("pin") { [weak self] object in
            guard let self, let index = Int(object), self.store.items.indices.contains(index) else { return }
            self.store.togglePin(self.store.items[index])
        }

        observe("delete") { [weak self] object in
            guard let self, let index = Int(object), self.store.items.indices.contains(index) else { return }
            self.store.delete(self.store.items[index])
        }

        observe("clear") { [weak self] object in
            self?.store.clear(keepPinned: object == "keeppinned")
        }

        observe("seed") { [weak self] _ in
            self?.seedDemoContent()
        }

        observe("dump") { [weak self] _ in
            self?.dumpState()
        }

        observe("search") { object in
            NotificationCenter.default.post(name: .iCopyTestSetQuery, object: object)
        }

        observe("select") { object in
            NotificationCenter.default.post(name: .iCopyTestMoveSelection, object: Int(object) ?? 1)
        }

        observe("appearance") { object in
            switch object {
            case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
            case "light": NSApp.appearance = NSAppearance(named: .aqua)
            default: NSApp.appearance = nil
            }
        }

        // MARK: Queue

        observe("queue-copy") { [weak self] _ in
            self?.queueCopyFromFrontmostApp()
        }

        /// Arms the same capture path ⌘⇧C uses, without synthesizing ⌘C — lets a
        /// script stage queue entries via pbcopy.
        observe("queue-arm") { [weak self] _ in
            self?.store.armQueueCapture()
        }

        observe("queue-next") { [weak self] _ in
            self?.pasteNextFromQueue()
        }

        observe("queue-clear") { [weak self] _ in
            self?.clearQueue(announce: false)
        }

        observe("select-all") { _ in
            AppDelegate.postKey(virtualKey: 0, flags: .maskCommand) // ⌘A
        }

        observe("sticky") { [weak self] object in
            self?.suppressAutoClose = object != "off"
        }

        // MARK: Quick Look

        observe("preview") { [weak self] object in
            guard let self else { return }
            if object.isEmpty {
                self.togglePreview(for: nil)
                return
            }
            guard let index = Int(object), self.store.items.indices.contains(index) else { return }
            self.togglePreview(for: self.store.items[index])
        }

        observe("preview-snapshot") { [weak self] object in
            self?.snapshotPreview(named: object.isEmpty ? "preview" : object)
        }

        // MARK: Diagnostics

        /// Renders the panel's own view hierarchy to a PNG. This is our own
        /// window, so it needs no screen-recording permission.
        observe("snapshot") { [weak self] object in
            self?.snapshotPanel(named: object.isEmpty ? "panel" : object)
        }
    }

    private func snapshotPreview(named name: String) {
        guard let view = previewContentView else { return }
        snapshot(view: view, named: name)
    }

    private func snapshotPanel(named name: String) {
        guard let view = panelContentView else { return }
        snapshot(view: view, named: name)
    }

    private func snapshot(view: NSView, named name: String) {
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)

        // A detached bitmap has no backdrop for the vibrancy view to sample, so
        // stand in a desktop tone that matches the panel's effective appearance.
        let isDark = view.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let backdrop = isDark
            ? NSColor(calibratedWhite: 0.13, alpha: 1)
            : NSColor(calibratedWhite: 0.92, alpha: 1)

        let canvas = NSImage(size: view.bounds.size)
        canvas.lockFocus()
        backdrop.setFill()
        NSRect(origin: .zero, size: view.bounds.size).fill()
        rep.draw(in: NSRect(origin: .zero, size: view.bounds.size))
        canvas.unlockFocus()

        guard let tiff = canvas.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:]) else { return }
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("icopy-\(name).png")
        try? png.write(to: url, options: .atomic)
        Self.appendTestResult([
            "snapshot": url.path,
            "effectiveAppearance": view.effectiveAppearance.name.rawValue,
            "systemAppearance": (UserDefaults.standard.string(forKey: "AppleInterfaceStyle") ?? "Light"),
        ])
    }

    private func dumpState() {
        struct Row: Encodable {
            let kind: String
            let preview: String
            let pinned: Bool
            let hasImageFile: Bool
            let source: String?
            let secret: Bool
            let stub: Bool
            let hasBlob: Bool
            let hasRTF: Bool
            let hasHTML: Bool
            let singleLine: Bool
            let code: Bool
            let structured: Bool
            let byteCount: Int?
            let expiresIn: Double?
        }
        struct Outcome: Encodable {
            let outcome: String
            let detail: String
        }
        struct State: Encodable {
            let axTrusted: Bool
            let autoPaste: Bool
            let hotkeyRegistered: Bool
            let panelVisible: Bool
            let previewVisible: Bool
            let previewItem: String?
            let openLatencyMS: Double
            let previewLatencyMS: Double
            let queueTotal: Int
            let queueNext: Int
            let perAppFormats: [String: String]
            let items: [Row]
            let outcomes: [Outcome]
        }
        let now = Date.now
        let rows = store.items.map {
            Row(
                kind: $0.kind.rawValue,
                preview: String($0.previewText.prefix(90)),
                pinned: $0.isPinned,
                hasImageFile: $0.imageFileName != nil,
                source: $0.sourceBundleID,
                secret: $0.secret,
                stub: $0.stub,
                hasBlob: $0.blobFileName != nil,
                hasRTF: $0.rtfFileName != nil,
                hasHTML: $0.htmlFileName != nil,
                singleLine: $0.singleLine,
                code: $0.codeLike,
                structured: $0.structured,
                byteCount: $0.byteCount,
                expiresIn: $0.expiresAt.map { $0.timeIntervalSince(now) }
            )
        }
        let state = State(
            axTrusted: AXIsProcessTrusted(),
            autoPaste: UserDefaults.standard.bool(forKey: SettingsKeys.autoPaste),
            hotkeyRegistered: HotKeyCenter.shared.isRegistered,
            panelVisible: isPanelVisible,
            previewVisible: isPreviewVisible,
            previewItem: previewedItemDescription,
            openLatencyMS: TestHooksBridge.lastOpenLatencyMS,
            previewLatencyMS: TestHooksBridge.lastPreviewLatencyMS,
            queueTotal: queue.total,
            queueNext: queue.nextNumber,
            perAppFormats: (UserDefaults.standard.dictionary(forKey: SettingsKeys.perAppPasteFormat) as? [String: String]) ?? [:],
            items: rows,
            outcomes: store.outcomes.prefix(15).map { Outcome(outcome: $0.outcome.rawValue, detail: $0.detail) }
        )
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("icopy-state.json")
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: url, options: .atomic)
        }
    }

    nonisolated static func appendTestResult(_ payload: [String: String]) {
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("icopy-test-results.jsonl")
        guard let data = try? JSONEncoder().encode(payload),
              let line = String(data: data, encoding: .utf8) else { return }
        let handle = (try? FileHandle(forWritingTo: url)) ?? {
            FileManager.default.createFile(atPath: url.path, contents: nil)
            return try? FileHandle(forWritingTo: url)
        }()
        handle?.seekToEndOfFile()
        handle?.write(Data((line + "\n").utf8))
        try? handle?.close()
    }

    private func seedDemoContent() {
        let seeds: [(ClipboardItem.Kind, String, String?)] = [
            (.text, "Ship the Liquid Glass popover by Friday — remember spring animations on the filter chips", "com.apple.Notes"),
            (.link, "https://developer.apple.com/design/human-interface-guidelines/materials", "com.apple.Safari"),
            (.text, "let glass = Glass.regular.tint(.blue).interactive()\nlet container = GlassEffectContainer(spacing: 6) {\n    chips\n}", "com.apple.dt.Xcode"),
            (.text, "“Simplicity is the ultimate sophistication.” — attributed to Leonardo da Vinci", "com.apple.Safari"),
            (.link, "https://github.com/CodeWithInferno/iCopy", "com.apple.Safari"),
            (.text, "Flat white, oat milk, extra shot — order for pickup at 9:40", "com.apple.MobileSMS"),
        ]

        for (kind, text, source) in seeds.reversed() {
            store.seed(kind: kind, text: text, source: source)
        }
        if let imageData = Self.demoImagePNG() {
            store.seedImage(pngData: imageData, source: "com.apple.screencaptureui")
        }
    }

    private static func demoImagePNG() -> Data? {
        let size = NSSize(width: 900, height: 560)
        let image = NSImage(size: size)
        image.lockFocus()

        let gradient = NSGradient(colors: [
            NSColor(calibratedRed: 0.24, green: 0.32, blue: 0.95, alpha: 1),
            NSColor(calibratedRed: 0.45, green: 0.75, blue: 1.0, alpha: 1),
            NSColor(calibratedRed: 0.85, green: 0.55, blue: 0.98, alpha: 1),
        ])
        gradient?.draw(in: NSRect(origin: .zero, size: size), angle: 35)

        for (index, alpha) in [0.35, 0.25, 0.18].enumerated() {
            let inset = CGFloat(120 + index * 90)
            let circle = NSBezierPath(ovalIn: NSRect(
                x: size.width - inset - 160,
                y: 60 + CGFloat(index * 70),
                width: 320,
                height: 320
            ))
            NSColor.white.withAlphaComponent(alpha).setFill()
            circle.fill()
        }

        let card = NSBezierPath(roundedRect: NSRect(x: 90, y: 150, width: 420, height: 260), xRadius: 36, yRadius: 36)
        NSColor.white.withAlphaComponent(0.9).setFill()
        card.fill()
        image.unlockFocus()

        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }
}

extension ClipboardStore {
    func seed(kind: ClipboardItem.Kind, text: String, source: String?) {
        seedInsert(ClipboardItem(
            kind: kind,
            text: text,
            contentHash: sha256Hex(Data("seed:\(text)".utf8)),
            sourceBundleID: source,
            byteCount: text.utf8.count,
            singleLineFlag: ContentFlags.isSingleLine(text),
            codeFlag: ContentFlags.looksLikeCode(text, sourceBundleID: source)
        ))
    }

    func seedImage(pngData: Data, source: String?) {
        let id = UUID()
        guard let ingested = storage.ingestImage(data: pngData, id: id) else { return }
        seedInsert(ClipboardItem(
            id: id,
            kind: .image,
            text: "Image",
            contentHash: sha256Hex(pngData),
            sourceBundleID: source,
            imageFileName: ingested.imageFileName,
            thumbFileName: ingested.thumbFileName,
            pixelWidth: ingested.pixelWidth,
            pixelHeight: ingested.pixelHeight,
            byteCount: ingested.byteCount
        ))
    }
}
