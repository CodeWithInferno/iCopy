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
    var onMarkSecret: (() -> Void)?
    var onMarkNotSecret: (() -> Void)?

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    var body: some View {
        HStack(spacing: 10) {
            artwork

            VStack(alignment: .leading, spacing: 2) {
                Text(item.previewText)
                    .font(.system(size: 12.5))
                    .lineLimit(item.kind == .image ? 1 : 2)
                    .foregroundStyle(.primary)
                subtitle
            }

            Spacer(minLength: 4)

            if isSelected {
                HStack(spacing: 3) {
                    RowActionButton(
                        systemName: item.isPinned ? "pin.slash" : "pin",
                        help: item.isPinned ? "Unpin (⌘P)" : "Pin (⌘P)",
                        action: onPin
                    )
                    RowActionButton(systemName: "trash", help: "Delete (⌘⌫)", action: onDelete)
                }
            } else if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.orange.opacity(0.9))
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isSelected ? Color.accentColor.opacity(0.15) : .clear)
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onTapGesture(perform: onCopy)
        .contextMenu { contextItems }
    }

    private var subtitle: some View {
        HStack(spacing: 5) {
            if let icon = AppIconCache.icon(forBundleID: item.sourceBundleID) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 12, height: 12)
                    .clipShape(RoundedRectangle(cornerRadius: 3))
            }
            Text(timeLabel)
            Text("·")
            Text(item.detailText)
            if item.secret, let expires = item.expiresAt, expires > now {
                Text("·")
                HStack(spacing: 2) {
                    Image(systemName: "timer")
                    Text(timerInterval: now...expires, countsDown: true)
                }
                .foregroundStyle(.orange)
            }
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.tertiary)
        .lineLimit(1)
    }

    private var timeLabel: String {
        if now.timeIntervalSince(item.copiedAt) < 5 {
            return "Just now"
        }
        return Self.relativeFormatter.localizedString(for: item.copiedAt, relativeTo: now)
    }

    @ViewBuilder
    private var artwork: some View {
        if item.secret || item.stub {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(item.tint.opacity(0.13))
                Image(systemName: item.iconName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(item.tint)
            }
            .frame(width: 30, height: 30)
        } else {
            switch item.kind {
            case .image:
                ThumbnailView(fileName: item.thumbFileName, storage: storage)
            case .file:
                FileIconView(path: item.fileURLs?.first)
            case .text, .link:
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(item.tint.opacity(0.13))
                    Image(systemName: item.iconName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(item.tint)
                }
                .frame(width: 30, height: 30)
            }
        }
    }

    @ViewBuilder
    private var contextItems: some View {
        if !item.stub {
            Button("Copy", action: onCopy)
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
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(hovering ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                .frame(width: 22, height: 22)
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
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(.quaternary.opacity(0.5))
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 13))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: 48, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(.quaternary, lineWidth: 1)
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
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 34, height: 34)
    }
}
