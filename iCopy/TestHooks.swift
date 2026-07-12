//
//  TestHooks.swift
//  iCopy
//

import AppKit

/// Distributed-notification hooks for end-to-end testing and demo staging.
/// Only installed when the app is launched with `--test-hooks`; inert otherwise.
extension AppDelegate {
    func installTestHooks() {
        let center = DistributedNotificationCenter.default()
        let prefix = "com.pratham.iCopy.test."

        center.addObserver(forName: .init(prefix + "toggle"), object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.async { self?.togglePopover() }
        }

        center.addObserver(forName: .init(prefix + "copy"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self, let index = Int(note.object as? String ?? ""),
                      self.store.items.indices.contains(index) else { return }
                let item = self.store.items[index]
                self.store.pasteboardWrite(item, format: PasteEngine.choose(item: item, destBundleID: nil, force: .none))
            }
        }

        // Exercises the exact row-click path, including activation + synthetic ⌘V.
        // Object: "<index>" or "<index> plain" / "<index> rich" for force modifiers.
        center.addObserver(forName: .init(prefix + "paste"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self else { return }
                let parts = (note.object as? String ?? "").split(separator: " ")
                guard let first = parts.first, let index = Int(first),
                      self.store.items.indices.contains(index) else { return }
                let force: PasteForce = parts.count > 1 ? (parts[1] == "plain" ? .plain : parts[1] == "rich" ? .rich : .none) : .none
                self.copyAndDismiss(self.store.items[index], force: force)
            }
        }

        // Pure decision probe: object "<index>|<destBundleID>" → appends result to dump file path.
        center.addObserver(forName: .init(prefix + "decide"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self else { return }
                let parts = (note.object as? String ?? "").split(separator: "|", maxSplits: 1).map(String.init)
                guard parts.count == 2, let index = Int(parts[0]),
                      self.store.items.indices.contains(index) else { return }
                let format = PasteEngine.choose(item: self.store.items[index], destBundleID: parts[1], force: .none)
                Self.appendTestResult(["decide": "\(parts[1])=\(format.rawValue)"])
            }
        }

        // Classifier probe: object "<text>|<sourceBundleID>|<level>".
        center.addObserver(forName: .init(prefix + "classify"), object: nil, queue: .main) { note in
            DispatchQueue.main.async {
                let parts = (note.object as? String ?? "").split(separator: "|", maxSplits: 2).map(String.init)
                guard parts.count == 3 else { return }
                let level = SecretDetection(rawValue: parts[2]) ?? .normal
                let result = SecretClassifier.classify(text: parts[0], sourceBundleID: parts[1].isEmpty ? nil : parts[1], level: level)
                Self.appendTestResult(["classify": result.map { "\($0.label)|soft=\($0.isSoft)" } ?? "none"])
            }
        }

        // Keychain ACL probe for an item index: proves the payload demands user presence.
        center.addObserver(forName: .init(prefix + "aclcheck"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self, let index = Int(note.object as? String ?? ""),
                      self.store.items.indices.contains(index),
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
        }

        center.addObserver(forName: .init(prefix + "keychain"), object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.async {
                guard let keychain = self?.store.keychain else { return }
                Task.detached {
                    Self.appendTestResult([
                        "keychain": keychain.selfTest(),
                        "vaultAvailable": String(keychain.isVaultAvailable),
                    ])
                }
            }
        }

        center.addObserver(forName: .init(prefix + "marksecret"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self, let index = Int(note.object as? String ?? ""),
                      self.store.items.indices.contains(index) else { return }
                self.store.markSecret(self.store.items[index])
            }
        }

        center.addObserver(forName: .init(prefix + "pin"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self, let index = Int(note.object as? String ?? ""),
                      self.store.items.indices.contains(index) else { return }
                self.store.togglePin(self.store.items[index])
            }
        }

        center.addObserver(forName: .init(prefix + "delete"), object: nil, queue: .main) { [weak self] note in
            DispatchQueue.main.async {
                guard let self, let index = Int(note.object as? String ?? ""),
                      self.store.items.indices.contains(index) else { return }
                self.store.delete(self.store.items[index])
            }
        }

        center.addObserver(forName: .init(prefix + "clear"), object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.async { self?.store.clear(keepPinned: false) }
        }

        center.addObserver(forName: .init(prefix + "seed"), object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.async { self?.seedDemoContent() }
        }

        center.addObserver(forName: .init(prefix + "dump"), object: nil, queue: .main) { [weak self] _ in
            DispatchQueue.main.async { self?.dumpState() }
        }

        center.addObserver(forName: .init(prefix + "search"), object: nil, queue: .main) { note in
            let text = note.object as? String ?? ""
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .iCopyTestSetQuery, object: text)
            }
        }

        center.addObserver(forName: .init(prefix + "select"), object: nil, queue: .main) { note in
            let delta = Int(note.object as? String ?? "1") ?? 1
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .iCopyTestMoveSelection, object: delta)
            }
        }

        center.addObserver(forName: .init(prefix + "appearance"), object: nil, queue: .main) { note in
            DispatchQueue.main.async {
                switch note.object as? String {
                case "dark": NSApp.appearance = NSAppearance(named: .darkAqua)
                case "light": NSApp.appearance = NSAppearance(named: .aqua)
                default: NSApp.appearance = nil
                }
            }
        }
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
            let perAppFormats: [String: String]
            let items: [Row]
            let outcomes: [Outcome]
        }
        let now = Date.now
        let rows = store.items.map {
            Row(
                kind: $0.kind.rawValue,
                preview: String($0.text.prefix(80)),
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
        let pasteboardless: [(ClipboardItem.Kind, String, String?)] = [
            (.text, "Ship the Liquid Glass popover by Friday — remember spring animations on the filter chips ✨", "com.apple.Notes"),
            (.link, "https://developer.apple.com/design/human-interface-guidelines/materials", "com.apple.Safari"),
            (.text, "let glass = Glass.regular.tint(.blue).interactive()", "com.apple.dt.Xcode"),
            (.text, "“Simplicity is the ultimate sophistication.” — attributed to Leonardo da Vinci", "com.apple.Safari"),
            (.link, "https://github.com", "com.apple.Safari"),
            (.text, "Flat white, oat milk, extra shot — order for pickup at 9:40", "com.apple.MobileSMS"),
        ]

        for (kind, text, source) in pasteboardless.reversed() {
            store.seed(kind: kind, text: text, source: source)
        }
        if let imageData = Self.demoImagePNG() {
            store.seedImage(pngData: imageData, source: "com.apple.screencaptureui")
        }
    }

    /// Draws a colorful sample image so demo history has a real thumbnail
    /// without touching anything personal on the machine.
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
            let circle = NSBezierPath(ovalIn: NSRect(x: size.width - inset - 160, y: 60 + CGFloat(index * 70), width: 320, height: 320))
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
    /// Test-hook helpers so the demo can stage believable history quickly.
    func seed(kind: ClipboardItem.Kind, text: String, source: String?) {
        let item = ClipboardItem(
            kind: kind,
            text: text,
            contentHash: sha256Hex(Data("seed:\(text)".utf8)),
            sourceBundleID: source,
            byteCount: text.utf8.count
        )
        seedInsert(item)
    }

    func seedImage(pngData: Data, source: String?) {
        let id = UUID()
        guard let ingested = storage.ingestImage(data: pngData, id: id) else { return }
        let item = ClipboardItem(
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
        )
        seedInsert(item)
    }
}
