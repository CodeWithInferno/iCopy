//
//  HistoryRowView.swift
//  iCopy
//

import SwiftUI

struct HistoryRow: View {
    let item: ClipboardItem
    let isSelected: Bool
    let now: Date
    let storage: HistoryStorage
    let onCopy: () -> Void
    let onPin: () -> Void
    let onDelete: () -> Void
    var onQueue: (() -> Void)?
    var onQuickLook: (() -> Void)?
    var onMarkSecret: (() -> Void)?
    var onMarkNotSecret: (() -> Void)?

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    var body: some View {
        HStack(alignment: .center, spacing: 9) {
            Image(systemName: item.iconName)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(.tertiary)
                .frame(width: 14)

            VStack(alignment: .leading, spacing: 2) {
                content
                metadata
            }

            Spacer(minLength: 2)

            if isSelected {
                HStack(spacing: 1) {
                    RowActionButton(
                        systemName: item.isPinned ? "pin.slash" : "pin",
                        help: item.isPinned ? "Unpin (⌘P)" : "Pin (⌘P)",
                        action: onPin
                    )
                    RowActionButton(systemName: "trash", help: "Delete (⌘⌫)", action: onDelete)
                }
            } else if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .frame(minHeight: 36)
        .background(selection)
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .onTapGesture(perform: onCopy)
        .contextMenu { contextItems }
    }

    /// Selection whispers: a low-alpha accent wash with a hairline edge. The
    /// content layer keeps its normal text colours.
    @ViewBuilder
    private var selection: some View {
        if isSelected {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.accentColor.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.accentColor.opacity(0.22), lineWidth: 0.5)
                )
        }
    }

    @ViewBuilder
    private var content: some View {
        switch item.kind {
        case .image:
            ThumbnailView(fileName: item.thumbFileName, storage: storage)
        case .file:
            HStack(spacing: 5) {
                FileIconView(path: item.fileURLs?.first)
                previewLabel
            }
        case .text, .link:
            previewLabel
        }
    }

    private var previewLabel: some View {
        Text(item.previewText)
            .font(item.codeLike && !item.secret
                ? .system(size: 12, design: .monospaced)
                : .system(size: 13))
            .foregroundStyle(item.secret ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
            .lineLimit(1)
            .truncationMode(item.kind == .link ? .middle : .tail)
    }

    private var metadata: some View {
        HStack(spacing: 4) {
            if let icon = AppIconCache.icon(forBundleID: item.sourceBundleID) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 12, height: 12)
                    .opacity(0.6)
            }
            Text(timeLabel)
            if let detail = item.detailText {
                Text("·")
                Text(detail)
            }
            if item.secret, let expires = item.expiresAt, expires > now {
                Text("·")
                Text(timerInterval: now...expires, countsDown: true)
            }
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    private var timeLabel: String {
        let elapsed = now.timeIntervalSince(item.copiedAt)
        if elapsed < 60 { return "now" }
        return Self.relativeFormatter.localizedString(for: item.copiedAt, relativeTo: now)
    }

    @ViewBuilder
    private var contextItems: some View {
        if !item.stub {
            Button("Paste", action: onCopy)
            if let onQuickLook {
                Button("Quick Look", action: onQuickLook)
            }
            if let onQueue {
                Button("Add to Queue", action: onQueue)
            }
        }
        Button(item.isPinned ? "Unpin" : "Pin", action: onPin)
        if item.kind == .image, let name = item.imageFileName {
            Button("Open in Preview") {
                NSWorkspace.shared.open(storage.imagesDirectory.appendingPathComponent(name))
            }
        }
        if item.kind == .link, let url = URL(string: item.text) {
            Button("Open Link") {
                NSWorkspace.shared.open(url)
            }
        }
        if item.secret {
            Button("Not a Secret…") { onMarkNotSecret?() }
        } else if item.kind == .text || item.kind == .link, !item.stub {
            Button("Mark as Secret") { onMarkSecret?() }
        }
        Divider()
        Button("Delete", role: .destructive, action: onDelete)
    }
}

struct RowActionButton: View {
    let systemName: String
    let help: String
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(hovering ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                .frame(width: 19, height: 19)
                .background(Circle().fill(hovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear)))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(help)
    }
}

struct ThumbnailView: View {
    let fileName: String?
    let storage: HistoryStorage

    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Rectangle().fill(.quaternary.opacity(0.4))
            }
        }
        .frame(width: 52, height: 30)
        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .strokeBorder(.quaternary, lineWidth: 0.5)
        )
        .task(id: fileName) {
            guard image == nil, let fileName else { return }
            let storage = storage
            image = await Task.detached(priority: .utility) {
                storage.thumbnail(named: fileName)
            }.value
        }
    }
}

struct FileIconView: View {
    let path: String?

    var body: some View {
        Group {
            if let path {
                Image(nsImage: NSWorkspace.shared.icon(forFile: path))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "doc")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 14, height: 14)
    }
}
