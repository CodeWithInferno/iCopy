//
//  ClipboardStore.swift
//  iCopy
//

import AppKit
import Combine
import os.log

@MainActor
final class ClipboardStore: ObservableObject {
    @Published private(set) var items: [ClipboardItem] = []
    @Published private(set) var isPaused = false

    let storage = HistoryStorage()

    private let watcher = PasteboardWatcher()
    private let ioQueue = DispatchQueue(label: "com.pratham.iCopy.storage", qos: .utility)
    private var pendingSave: DispatchWorkItem?
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "iCopy", category: "store")

    private var maxItems: Int {
        max(10, UserDefaults.standard.integer(forKey: SettingsKeys.maxItems))
    }

    init() {
        items = storage.load()
        migrateLegacyHistoryIfNeeded()

        let snapshot = items
        ioQueue.async { [storage] in
            storage.removeOrphans(referencedBy: snapshot)
        }

        watcher.onChange = { [weak self] pasteboard in
            self?.capture(from: pasteboard)
        }
        watcher.start()

        NotificationCenter.default.addObserver(forName: .iCopyLimitChanged, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.enforceLimit()
                self?.scheduleSave()
            }
        }
    }

    // MARK: - Capture

    private func capture(from pasteboard: NSPasteboard) {
        let types = pasteboard.types ?? []
        guard !types.contains(.concealed), !types.contains(.transient) else { return }

        let source = NSWorkspace.shared.frontmostApplication?.bundleIdentifier

        let fileOptions: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: fileOptions) as? [URL],
           !urls.isEmpty {
            addFileItem(urls: urls, source: source)
            return
        }

        if let data = pasteboard.data(forType: .png) ?? pasteboard.data(forType: .tiff) {
            addImageItem(data: data, source: source)
            return
        }

        if let string = pasteboard.string(forType: .string),
           !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard string.count <= Limits.maxTextLength else { return }
            let rtf = pasteboard.data(forType: .rtf).flatMap { $0.count <= Limits.maxRTFBytes ? $0 : nil }
            addTextItem(string, rtf: rtf, source: source)
        }
    }

    private func addTextItem(_ string: String, rtf: Data?, source: String?) {
        let isLink = Self.isSingleWebLink(string)
        let hash = sha256Hex(Data(string.utf8))
        if promoteExisting(hash: hash) { return }

        let id = UUID()
        var rtfName: String?
        if let rtf, !isLink {
            rtfName = storage.writeRTF(rtf, id: id)
        }

        insertNew(ClipboardItem(
            id: id,
            kind: isLink ? .link : .text,
            text: string,
            contentHash: hash,
            sourceBundleID: source,
            rtfFileName: rtfName,
            byteCount: string.utf8.count
        ))
    }

    private func addImageItem(data: Data, source: String?) {
        Task.detached(priority: .userInitiated) { [weak self, storage] in
            let hash = sha256Hex(data)
            if await self?.promoteExisting(hash: hash) == true { return }

            let id = UUID()
            guard let ingested = storage.ingestImage(data: data, id: id) else { return }
            let item = ClipboardItem(
                id: id,
                kind: .image,
                text: "Image",
                contentHash: hash,
                sourceBundleID: source,
                imageFileName: ingested.imageFileName,
                thumbFileName: ingested.thumbFileName,
                pixelWidth: ingested.pixelWidth,
                pixelHeight: ingested.pixelHeight,
                byteCount: ingested.byteCount
            )
            await self?.insertNew(item)
        }
    }

    private func addFileItem(urls: [URL], source: String?) {
        let paths = urls.map(\.path)
        let hash = sha256Hex(Data(paths.joined(separator: "\n").utf8))
        if promoteExisting(hash: hash) { return }

        let names = urls.map(\.lastPathComponent).joined(separator: ", ")
        insertNew(ClipboardItem(
            kind: .file,
            text: names,
            contentHash: hash,
            sourceBundleID: source,
            fileURLs: paths
        ))
    }

    private static func isSingleWebLink(_ string: String) -> Bool {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.contains(where: \.isWhitespace),
              let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased() else { return false }
        return (scheme == "http" || scheme == "https") && url.host() != nil
    }

    // MARK: - Mutations

    private func promoteExisting(hash: String) -> Bool {
        guard let index = items.firstIndex(where: { $0.contentHash == hash }) else { return false }
        var item = items.remove(at: index)
        item.copiedAt = .now
        items.insert(item, at: 0)
        scheduleSave()
        return true
    }

    /// Direct insert used by the `--test-hooks` demo seeding path.
    func seedInsert(_ item: ClipboardItem) {
        insertNew(item)
    }

    private func insertNew(_ item: ClipboardItem) {
        if items.contains(where: { $0.contentHash == item.contentHash }) {
            ioQueue.async { [storage] in storage.deleteAssets(of: item) }
            return
        }
        items.insert(item, at: 0)
        enforceLimit()
        scheduleSave()
    }

    func copyToPasteboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        switch item.kind {
        case .text:
            pasteboard.setString(item.text, forType: .string)
            if let rtfName = item.rtfFileName, let rtf = storage.rtfData(named: rtfName) {
                pasteboard.setData(rtf, forType: .rtf)
            }
        case .link:
            pasteboard.setString(item.text, forType: .string)
        case .image:
            // Write concrete data (not lazy object promises) so a paste still
            // succeeds even if iCopy quits before the target app asks for it.
            if let name = item.imageFileName, let data = storage.imageData(named: name) {
                pasteboard.setData(data, forType: .png)
                if let tiff = NSBitmapImageRep(data: data)?.tiffRepresentation {
                    pasteboard.setData(tiff, forType: .tiff)
                }
            }
        case .file:
            let urls = (item.fileURLs ?? []).map { URL(fileURLWithPath: $0) }
            if !urls.isEmpty {
                let pasteboardItems = urls.map { url -> NSPasteboardItem in
                    let pasteboardItem = NSPasteboardItem()
                    pasteboardItem.setString(url.absoluteString, forType: .fileURL)
                    pasteboardItem.setString(url.path, forType: .string)
                    return pasteboardItem
                }
                pasteboard.writeObjects(pasteboardItems)
            } else {
                pasteboard.setString(item.text, forType: .string)
            }
        }

        watcher.syncChangeCount()

        if let index = items.firstIndex(where: { $0.id == item.id }) {
            var moved = items.remove(at: index)
            moved.copiedAt = .now
            items.insert(moved, at: 0)
            scheduleSave()
        }
    }

    func togglePin(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isPinned.toggle()
        enforceLimit()
        scheduleSave()
    }

    func delete(_ item: ClipboardItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        let removed = items.remove(at: index)
        ioQueue.async { [storage] in storage.deleteAssets(of: removed) }
        scheduleSave()
    }

    func clear(keepPinned: Bool) {
        let removed = keepPinned ? items.filter { !$0.isPinned } : items
        items = keepPinned ? items.filter(\.isPinned) : []
        ioQueue.async { [storage] in
            for item in removed { storage.deleteAssets(of: item) }
        }
        scheduleSave()
    }

    func setPaused(_ paused: Bool) {
        isPaused = paused
        paused ? watcher.stop() : watcher.start()
    }

    func enforceLimit() {
        let limit = maxItems
        var unpinnedCount = items.lazy.filter { !$0.isPinned }.count
        guard unpinnedCount > limit else { return }

        var removed: [ClipboardItem] = []
        var index = items.count - 1
        while unpinnedCount > limit, index >= 0 {
            if !items[index].isPinned {
                removed.append(items.remove(at: index))
                unpinnedCount -= 1
            }
            index -= 1
        }
        ioQueue.async { [storage] in
            for item in removed { storage.deleteAssets(of: item) }
        }
    }

    // MARK: - Saving

    private func scheduleSave() {
        pendingSave?.cancel()
        let snapshot = items
        let work = DispatchWorkItem { [storage] in
            storage.save(snapshot)
        }
        pendingSave = work
        ioQueue.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    /// Synchronous save for app termination.
    func flushSave() {
        pendingSave?.cancel()
        pendingSave = nil
        storage.save(items)
    }

    // MARK: - Legacy migration

    /// The pre-rewrite app kept history in UserDefaults. Import it once, then clean up.
    private func migrateLegacyHistoryIfNeeded() {
        struct LegacyItem: Decodable {
            let id: UUID
            let content: String
            let date: Date
            let type: String
            let imageFileName: String?
        }

        let defaults = UserDefaults.standard
        guard let data = defaults.data(forKey: "clipboardHistory") else { return }
        defer { defaults.removeObject(forKey: "clipboardHistory") }
        guard items.isEmpty,
              let legacy = try? JSONDecoder().decode([LegacyItem].self, from: data) else { return }

        var migrated: [ClipboardItem] = []
        for old in legacy.sorted(by: { $0.date > $1.date }) {
            if old.type == "image" {
                guard let fileName = old.imageFileName,
                      let ingested = storage.adoptLegacyImage(named: fileName, id: old.id),
                      let hash = storage.imageContentHash(named: fileName) else { continue }
                migrated.append(ClipboardItem(
                    id: old.id,
                    kind: .image,
                    text: "Image",
                    copiedAt: old.date,
                    contentHash: hash,
                    imageFileName: ingested.imageFileName,
                    thumbFileName: ingested.thumbFileName,
                    pixelWidth: ingested.pixelWidth,
                    pixelHeight: ingested.pixelHeight,
                    byteCount: ingested.byteCount
                ))
            } else {
                migrated.append(ClipboardItem(
                    id: old.id,
                    kind: Self.isSingleWebLink(old.content) ? .link : .text,
                    text: old.content,
                    copiedAt: old.date,
                    contentHash: sha256Hex(Data(old.content.utf8)),
                    byteCount: old.content.utf8.count
                ))
            }
        }

        guard !migrated.isEmpty else { return }
        log.info("Migrated \(migrated.count) items from legacy storage")
        items = migrated
        flushSave()
    }
}
