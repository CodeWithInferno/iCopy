//
//  HistoryView.swift
//  iCopy
//

import SwiftUI

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all, text, links, images, files, secrets

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .text: "Text"
        case .links: "Links"
        case .images: "Images"
        case .files: "Files"
        case .secrets: "Secrets"
        }
    }

    func matches(_ item: ClipboardItem) -> Bool {
        switch self {
        case .all: true
        case .text: item.kind == .text && !item.secret
        case .links: item.kind == .link
        case .images: item.kind == .image
        case .files: item.kind == .file
        case .secrets: item.secret
        }
    }
}

enum TimeFilter: String, CaseIterable, Identifiable {
    case any, today, week, older

    var id: String { rawValue }

    var title: String {
        switch self {
        case .any: "Any time"
        case .today: "Today"
        case .week: "Past 7 days"
        case .older: "Older"
        }
    }

    func matches(_ item: ClipboardItem, now: Date) -> Bool {
        let age = now.timeIntervalSince(item.copiedAt)
        switch self {
        case .any: return true
        case .today: return Calendar.current.isDateInToday(item.copiedAt)
        case .week: return age <= 7 * 86_400
        case .older: return age > 7 * 86_400
        }
    }
}

struct HistoryView: View {
    @ObservedObject var store: ClipboardStore
    @ObservedObject var context: SessionContext
    @ObservedObject var queue: PasteQueue
    let onCopy: (ClipboardItem, PasteForce, Bool) -> Void
    let onQueue: (ClipboardItem) -> Void
    let onPreview: (ClipboardItem?) -> Void
    let onSelectionChange: (ClipboardItem?) -> Void
    let onDismiss: () -> Void
    let onOpenSettings: () -> Void

    @State private var query = ""
    @State private var filter: HistoryFilter = .all
    @State private var timeFilter: TimeFilter = .any
    @State private var sourceFilter: String?
    @State private var selectedID: UUID?
    @State private var scrollTarget: UUID?
    @State private var confirmClear = false
    @FocusState private var searchFocused: Bool

    private var filtersActive: Bool { timeFilter != .any || sourceFilter != nil }

    private func visible(now: Date) -> [ClipboardItem] {
        store.items.filter { item in
            filter.matches(item)
                && timeFilter.matches(item, now: now)
                && (sourceFilter == nil || item.sourceBundleID == sourceFilter)
                && Search.matches(item, query: query)
        }
    }

    private var flat: [ClipboardItem] {
        let items = visible(now: .now)
        return items.filter(\.isPinned) + items.filter { !$0.isPinned }
    }

    private var selectedItem: ClipboardItem? { flat.first { $0.id == selectedID } }

    var body: some View {
        VStack(spacing: 0) {
            header
            if flat.isEmpty {
                emptyState
            } else {
                list
            }
            footer
        }
        .frame(width: 384, height: 520)
        // The window's NSVisualEffectView supplies the background and the
        // rounded corners, so nothing here paints an opaque colour.
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.separator, lineWidth: 0.5)
        )
        .onChange(of: context.presentationID) { _, _ in resetForOpen() }
        .onAppear { resetForOpen() }
        .onChange(of: flat.map(\.id)) { _, ids in
            if selectedID == nil || !ids.contains(where: { $0 == selectedID }) {
                selectedID = ids.first
            }
        }
        .onChange(of: selectedID) { _, _ in
            onSelectionChange(selectedItem)
        }
        .onReceive(NotificationCenter.default.publisher(for: .iCopyTestSetQuery)) { note in
            guard CommandLine.arguments.contains("--test-hooks") else { return }
            withAnimation(.snappy(duration: 0.2)) { query = note.object as? String ?? "" }
        }
        .onReceive(NotificationCenter.default.publisher(for: .iCopyTestMoveSelection)) { note in
            guard CommandLine.arguments.contains("--test-hooks") else { return }
            withAnimation(.snappy(duration: 0.2)) { moveSelection(note.object as? Int ?? 1) }
        }
        .confirmationDialog("Clear clipboard history?", isPresented: $confirmClear) {
            Button("Clear Unpinned", role: .destructive) { store.clear(keepPinned: true) }
            Button("Clear Everything, Including Pins", role: .destructive) { store.clear(keepPinned: false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Pinned clips are kept unless you choose to clear everything.")
        }
    }

    private func resetForOpen() {
        query = ""
        filter = .all
        timeFilter = .any
        sourceFilter = nil
        selectedID = flat.first?.id
        searchFocused = true
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.tertiary)
                    TextField("Search", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                        .focused($searchFocused)
                        .onKeyPress(phases: [.down, .repeat]) { handleKey($0) }
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 9)
                .frame(height: 28)
                .glassEffect(.regular, in: .capsule)

                filterMenu
                closeButton
            }

            chips
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 7)
        .background(
            // Drag the panel by its header (§ panel is free-floating).
            Color.clear.contentShape(Rectangle()).gesture(WindowDragGesture())
        )
    }

    private var filterMenu: some View {
        Menu {
            Picker("Time", selection: $timeFilter) {
                ForEach(TimeFilter.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.inline)

            if !sourceApps.isEmpty {
                Picker("App", selection: $sourceFilter) {
                    Text("Any app").tag(String?.none)
                    ForEach(sourceApps, id: \.self) { bundleID in
                        Text(appName(bundleID)).tag(String?.some(bundleID))
                    }
                }
                .pickerStyle(.inline)
            }
        } label: {
            Image(systemName: filtersActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                .font(.system(size: 12, weight: .medium))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: 28, height: 28)
        .glassEffect(.regular.interactive(), in: .circle)
        .help("Filter by time or app")
    }

    private var closeButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .frame(width: 28, height: 28)
        .glassEffect(.regular.interactive(), in: .circle)
        .help("Close (Esc)")
    }

    private var sourceApps: [String] {
        var seen: [String] = []
        for item in store.items {
            if let id = item.sourceBundleID, !seen.contains(id) { seen.append(id) }
        }
        return Array(seen.prefix(8))
    }

    private func appName(_ bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path)
    }

    /// A quiet segmented control: text only, with a low-alpha capsule marking the
    /// active filter. No colour — the accent budget belongs to the selection.
    private var chips: some View {
        HStack(spacing: 2) {
            ForEach(HistoryFilter.allCases) { chip in
                let isOn = filter == chip
                Button {
                    withAnimation(.snappy(duration: 0.24)) { filter = chip }
                } label: {
                    Text(chip.title)
                        .font(.system(size: 11, weight: isOn ? .semibold : .regular))
                        .foregroundStyle(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule().fill(isOn ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear))
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - List

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                TimelineView(.periodic(from: .now, by: 30)) { timeline in
                    let items = visible(now: timeline.date)
                    let pinned = items.filter(\.isPinned)
                    let recent = items.filter { !$0.isPinned }
                    LazyVStack(spacing: 1) {
                        if !pinned.isEmpty {
                            sectionHeader("Pinned")
                            rows(pinned, now: timeline.date)
                            if !recent.isEmpty { sectionHeader("Recent") }
                        }
                        rows(recent, now: timeline.date)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                }
            }
            .scrollIndicators(.automatic)
            .onChange(of: scrollTarget) { _, id in
                if let id { proxy.scrollTo(id, anchor: nil) }
            }
        }
    }

    @ViewBuilder
    private func rows(_ items: [ClipboardItem], now: Date) -> some View {
        ForEach(items) { item in
            HistoryRow(
                item: item,
                isSelected: selectedID == item.id,
                now: now,
                storage: store.storage,
                onCopy: { onCopy(item, clickForce(), clickKeepsOpen()) },
                onPin: { store.togglePin(item) },
                onDelete: { store.delete(item) },
                onQueue: { onQueue(item) },
                onQuickLook: {
                    selectedID = item.id
                    onPreview(item)
                },
                onMarkSecret: { store.markSecret(item) },
                onMarkNotSecret: { store.markNotSecret(item) }
            )
            .id(item.id)
            .onHover { hovering in
                if hovering { selectedID = item.id }
            }
        }
    }

    /// ⌘-click forces plain, ⌥-click forces rich, ⇧-click keeps the panel open.
    private func clickForce() -> PasteForce {
        let flags = NSApp.currentEvent?.modifierFlags ?? []
        if flags.contains(.command) { return .plain }
        if flags.contains(.option) { return .rich }
        return .none
    }

    private func clickKeepsOpen() -> Bool {
        NSApp.currentEvent?.modifierFlags.contains(.shift) ?? false
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 9.5, weight: .semibold))
                .kerning(0.6)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.top, 7)
        .padding(.bottom, 1)
    }

    // MARK: - Empty & footer

    private var emptyState: some View {
        VStack {
            if query.isEmpty, filter == .all, !filtersActive {
                ContentUnavailableView {
                    Label("No Clips Yet", systemImage: "clipboard")
                } description: {
                    Text("⌘⇧V opens iCopy anywhere.\n⏎ pastes. A lock means secret.")
                }
            } else {
                ContentUnavailableView.search
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                if store.isPaused {
                    Label("Paused", systemImage: "pause.fill")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                } else if queue.isActive {
                    Label("Queue \(queue.nextNumber)/\(queue.total) · ⌘⌥V", systemImage: "list.number")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                } else {
                    Text(footerHint)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                Button {
                    confirmClear = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 10.5, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(store.items.isEmpty)
                .help("Clear history")
                Button {
                    onOpenSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 10.5, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .help("Settings")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    /// Live paste hint: what ⏎ will do, and where (§3.5D).
    private var footerHint: String {
        guard let item = selectedItem else {
            let count = store.items.count
            return count == 1 ? "1 clip" : "\(count) clips"
        }
        if context.isPreviewOpen { return "Space or Esc closes preview · ↑↓ browses" }
        if item.stub { return "Not stored — copy it again" }
        if item.secret { return "⏎ unlocks, then pastes" }
        guard let destName = context.destinationName else { return "⏎ to paste · Space to preview" }
        if item.kind == .text, item.hasRich {
            let format = PasteEngine.choose(item: item, destBundleID: context.destinationBundleID, force: .none)
            return "⏎ \(format.rawValue) → \(destName) · ⌘⏎ plain · ⌥⏎ rich"
        }
        return "⏎ → \(destName) · Space previews"
    }

    // MARK: - Keyboard

    private func handleKey(_ press: KeyPress) -> KeyPress.Result {
        switch press.key {
        case .downArrow:
            moveSelection(1)
            return .handled
        case .upArrow:
            moveSelection(-1)
            return .handled
        case .space where query.isEmpty:
            // Space previews the selection — but only when you aren't typing a
            // search, where a space is just a space.
            guard press.phase == .down else { return .handled }
            onPreview(selectedItem)
            return .handled
        case .escape:
            guard press.phase == .down else { return .handled }
            // Esc closes the preview first, the panel second — and always wins.
            if context.isPreviewOpen {
                onPreview(nil)
            } else {
                onDismiss()
            }
            return .handled
        case .return:
            guard press.phase == .down, let item = selectedItem else { return .ignored }
            let force: PasteForce = press.modifiers.contains(.command)
                ? .plain
                : press.modifiers.contains(.option) ? .rich : .none
            onCopy(item, force, press.modifiers.contains(.shift))
            return .handled
        case .delete where press.modifiers.contains(.command):
            guard press.phase == .down, let item = selectedItem else { return .ignored }
            store.delete(item)
            return .handled
        case "p" where press.modifiers.contains(.command):
            guard press.phase == .down, let item = selectedItem else { return .ignored }
            store.togglePin(item)
            return .handled
        case "c" where press.modifiers.contains(.command) && press.modifiers.contains(.shift):
            guard press.phase == .down, let item = selectedItem else { return .ignored }
            onQueue(item)
            return .handled
        default:
            return .ignored
        }
    }

    private func moveSelection(_ delta: Int) {
        let items = flat
        guard !items.isEmpty else { return }
        guard let current = selectedID,
              let index = items.firstIndex(where: { $0.id == current }) else {
            selectedID = items.first?.id
            scrollTarget = selectedID
            return
        }
        let next = min(max(index + delta, 0), items.count - 1)
        selectedID = items[next].id
        scrollTarget = selectedID
    }
}

/// Substring first, then a subsequence fallback so "gthb" still finds github.com.
/// Secret bodies are never in the index, so they can only match their label (§7.3).
nonisolated enum Search {
    static func matches(_ item: ClipboardItem, query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !needle.isEmpty else { return true }

        var haystacks = [item.text.lowercased()]
        if let host = URL(string: item.text)?.host()?.lowercased() { haystacks.append(host) }
        if let source = item.sourceBundleID?.lowercased() { haystacks.append(source) }

        if haystacks.contains(where: { $0.contains(needle) }) { return true }
        return haystacks.contains { isSubsequence(needle, of: $0) }
    }

    private static func isSubsequence(_ needle: String, of haystack: String) -> Bool {
        guard needle.count >= 3 else { return false }
        var index = needle.startIndex
        for character in haystack where character == needle[index] {
            index = needle.index(after: index)
            if index == needle.endIndex { return true }
        }
        return false
    }
}
