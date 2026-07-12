//
//  HistoryView.swift
//  iCopy
//

import SwiftUI

enum HistoryFilter: String, CaseIterable, Identifiable {
    case all, text, links, images, files

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .text: "Text"
        case .links: "Links"
        case .images: "Images"
        case .files: "Files"
        }
    }

    func matches(_ item: ClipboardItem) -> Bool {
        switch self {
        case .all: true
        case .text: item.kind == .text
        case .links: item.kind == .link
        case .images: item.kind == .image
        case .files: item.kind == .file
        }
    }
}

struct HistoryView: View {
    @ObservedObject var store: ClipboardStore
    let onCopy: (ClipboardItem) -> Void
    let onDismiss: () -> Void
    let onOpenSettings: () -> Void

    @State private var query = ""
    @State private var filter: HistoryFilter = .all
    @State private var selectedID: UUID?
    @State private var scrollTarget: UUID?
    @State private var confirmClear = false
    @FocusState private var searchFocused: Bool

    private var filtered: [ClipboardItem] {
        store.items.filter { item in
            filter.matches(item) && (query.isEmpty || item.text.localizedCaseInsensitiveContains(query))
        }
    }

    private var pinned: [ClipboardItem] { filtered.filter(\.isPinned) }
    private var recent: [ClipboardItem] { filtered.filter { !$0.isPinned } }
    private var flat: [ClipboardItem] { pinned + recent }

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
        .frame(width: 384, height: 524)
        .onAppear {
            query = ""
            filter = .all
            selectedID = flat.first?.id
            searchFocused = true
        }
        .onChange(of: flat.map(\.id)) { _, ids in
            if selectedID == nil || !ids.contains(where: { $0 == selectedID }) {
                selectedID = ids.first
            }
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
            Button("Clear Everything", role: .destructive) { store.clear(keepPinned: false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes stored clips and their images from this Mac.")
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                TextField("Search your clipboard", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .focused($searchFocused)
                    .onKeyPress(.downArrow) { moveSelection(1); return .handled }
                    .onKeyPress(.upArrow) { moveSelection(-1); return .handled }
                    .onKeyPress(.return) { copySelected(); return .handled }
                    .onKeyPress(.escape) { onDismiss(); return .handled }
                    .onKeyPress(phases: .down) { handleCommandKeys($0) }
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .glassEffect(.regular, in: .capsule)

            filterChips
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var filterChips: some View {
        GlassEffectContainer(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(HistoryFilter.allCases) { chip in
                    let isOn = filter == chip
                    Button {
                        withAnimation(.snappy(duration: 0.28)) { filter = chip }
                    } label: {
                        Text(chip.title)
                            .font(.system(size: 11, weight: isOn ? .semibold : .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(isOn ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                    .glassEffect(
                        isOn ? .regular.tint(Color.accentColor).interactive() : .regular.interactive(),
                        in: .capsule
                    )
                }
                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - List

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    LazyVStack(spacing: 2) {
                        if !pinned.isEmpty {
                            sectionHeader("Pinned")
                            rows(pinned, now: context.date)
                            if !recent.isEmpty {
                                sectionHeader("Recent")
                            }
                        }
                        rows(recent, now: context.date)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                }
            }
            .scrollIndicators(.automatic)
            .onChange(of: scrollTarget) { _, id in
                if let id {
                    proxy.scrollTo(id, anchor: nil)
                }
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
                onCopy: { onCopy(item) },
                onPin: { store.togglePin(item) },
                onDelete: { store.delete(item) }
            )
            .id(item.id)
            .onHover { hovering in
                if hovering { selectedID = item.id }
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.7)
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 2)
    }

    // MARK: - Empty & footer

    private var emptyState: some View {
        VStack {
            if query.isEmpty, filter == .all {
                ContentUnavailableView {
                    Label("No Clips Yet", systemImage: "clipboard")
                } description: {
                    Text("Anything you copy will show up here.\nPress ⌘⇧V from any app to open iCopy.")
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
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.orange)
                } else {
                    Text(countLabel)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    confirmClear = true
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(store.items.isEmpty)
                .help("Clear history")
                Button {
                    onOpenSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .help("Settings")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }

    private var countLabel: String {
        let count = store.items.count
        return count == 1 ? "1 clip" : "\(count) clips"
    }

    // MARK: - Keyboard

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

    private func copySelected() {
        if let item = flat.first(where: { $0.id == selectedID }) {
            onCopy(item)
        }
    }

    private func handleCommandKeys(_ press: KeyPress) -> KeyPress.Result {
        guard press.modifiers.contains(.command),
              let item = flat.first(where: { $0.id == selectedID }) else { return .ignored }
        switch press.key {
        case .delete:
            store.delete(item)
            return .handled
        case "p":
            store.togglePin(item)
            return .handled
        default:
            return .ignored
        }
    }
}
