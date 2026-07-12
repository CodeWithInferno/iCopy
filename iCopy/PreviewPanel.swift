//
//  PreviewPanel.swift
//  iCopy
//

import AppKit
import Combine
import QuickLookUI
import SwiftUI

/// Display-only: the history panel keeps key focus, so ↑↓ / Space / Esc keep
/// working exactly as they do in Finder's Quick Look.
final class PreviewPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// An immutable NSAttributedString is safe to hand across threads; this makes
/// that explicit so the highlighter can run off the main actor.
struct RenderedText: @unchecked Sendable {
    let value: NSAttributedString
}

@MainActor
final class PreviewModel: ObservableObject {
    @Published var item: ClipboardItem?
    @Published var rendered = RenderedText(value: NSAttributedString())
    @Published var truncatedFrom: Int?
    @Published var isLoading = false
    @Published var revealedSecret: String?

    let storage: HistoryStorage

    init(storage: HistoryStorage) {
        self.storage = storage
    }

    var fileURL: URL? {
        guard let item else { return nil }
        switch item.kind {
        case .image:
            guard let name = item.imageFileName else { return nil }
            return storage.imagesDirectory.appendingPathComponent(name)
        case .file:
            guard let path = item.fileURLs?.first else { return nil }
            return URL(fileURLWithPath: path)
        default:
            return nil
        }
    }
}

struct ClipPreviewView: View {
    @ObservedObject var model: PreviewModel

    var body: some View {
        VStack(spacing: 0) {
            if let item = model.item {
                header(item)
                Divider().opacity(0.5)
                body(for: item)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                footer
            } else {
                Color.clear
            }
        }
        .frame(width: 640, height: 480)
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.separator, lineWidth: 0.5)
        )
    }

    private func header(_ item: ClipboardItem) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.iconName)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Text(title(for: item))
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
            Spacer(minLength: 8)
            Text(subtitle(for: item))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func title(for item: ClipboardItem) -> String {
        if item.secret { return "Locked clip" }
        switch item.kind {
        case .image: return "Image"
        case .file: return item.text
        case .link: return URL(string: item.text)?.host() ?? "Link"
        case .text: return item.codeLike ? "Code" : "Text"
        }
    }

    private func subtitle(for item: ClipboardItem) -> String {
        var parts: [String] = []
        if let detail = item.detailText { parts.append(detail) }
        if let bytes = item.byteCount, item.kind == .text, item.detailText == nil {
            parts.append(ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
        }
        if let truncated = model.truncatedFrom {
            parts.append("showing first \(ByteCountFormatter.string(fromByteCount: Int64(Limits.previewDisplayBytes), countStyle: .file)) of \(ByteCountFormatter.string(fromByteCount: Int64(truncated), countStyle: .file))")
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func body(for item: ClipboardItem) -> some View {
        if item.secret {
            secretCard(item)
        } else if item.stub {
            unavailableCard
        } else if item.kind == .image, let url = model.fileURL {
            // Drawn in-process from an ImageIO-downsampled copy: predictable cost,
            // and it renders wherever the app renders.
            ImagePreview(url: url, pixelSize: item.pixelSize)
        } else if item.kind == .file, let url = model.fileURL {
            // Arbitrary file types get native Quick Look rendering for free.
            QuickLookView(url: url)
        } else if item.kind == .link {
            linkCard(item)
        } else {
            textBody(item)
        }
    }

    private func textBody(_ item: ClipboardItem) -> some View {
        // TextKit, not SwiftUI's Text: a 200 KB clip in a single Text hangs the
        // main thread in CoreText typesetting. NSTextView lays out lazily.
        TextPreview(rendered: model.rendered)
    }

    private func linkCard(_ item: ClipboardItem) -> some View {
        // Deliberately offline: resolving a title or favicon would mean this app
        // makes a network request for something you copied. It never does.
        VStack(alignment: .leading, spacing: 12) {
            if let url = URL(string: item.text) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(url.host() ?? item.text)
                        .font(.system(size: 20, weight: .semibold))
                    if !url.path().isEmpty, url.path() != "/" {
                        Text(url.path())
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
                Text(item.text)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Button("Open in Browser") {
                    NSWorkspace.shared.open(url)
                }
                .controlSize(.regular)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
    }

    private func secretCard(_ item: ClipboardItem) -> some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 30))
                .foregroundStyle(.secondary)
            Text(item.text)
                .font(.system(size: 13, weight: .medium))
            if let revealed = model.revealedSecret {
                Text(revealed)
                    .font(.system(size: 13, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
            } else {
                Text("The contents stay in the Keychain. ⏎ pastes it after Touch ID.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var unavailableCard: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 28))
                .foregroundStyle(.secondary)
            Text("This clip was too large to store")
                .font(.system(size: 13, weight: .medium))
            Text("iCopy kept the record, not the contents. Copy it again to store it.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var footer: some View {
        HStack {
            Text("Space or Esc closes · ↑↓ browses")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}

/// Scrollable, selectable text backed by TextKit, which lays out only what's on
/// screen — the difference between an instant preview and a beachball.
struct TextPreview: NSViewRepresentable {
    let rendered: RenderedText

    final class Coordinator {
        var applied: NSAttributedString?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true

        if let textView = scroll.documentView as? NSTextView {
            textView.isEditable = false
            textView.isSelectable = true
            textView.drawsBackground = false
            textView.textContainerInset = NSSize(width: 12, height: 12)
            textView.isAutomaticQuoteSubstitutionEnabled = false
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let textView = scroll.documentView as? NSTextView else { return }
        guard context.coordinator.applied !== rendered.value else { return }
        context.coordinator.applied = rendered.value
        textView.textStorage?.setAttributedString(rendered.value)
        textView.scroll(.zero)
    }
}

/// Full-size image preview, decoded at display resolution rather than at the
/// image's native size — a 6000 px screenshot costs the same as a small one.
struct ImagePreview: View {
    let url: URL
    let pixelSize: (width: Int, height: Int)?

    @State private var image: NSImage?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ProgressView().controlSize(.small)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(12)
            .task(id: url) {
                let scale = NSScreen.main?.backingScaleFactor ?? 2
                let maxPixels = max(geometry.size.width, geometry.size.height) * scale
                image = await Task.detached(priority: .userInitiated) {
                    guard let data = try? Data(contentsOf: url),
                          let thumb = HistoryStorage.makeThumbnail(from: data, maxPixels: maxPixels),
                          let rep = NSBitmapImageRep(data: thumb) else { return nil }
                    let result = NSImage(size: rep.size)
                    result.addRepresentation(rep)
                    return result
                }.value
            }
        }
    }
}

/// Native Quick Look rendering for files.
struct QuickLookView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> QLPreviewView {
        let view = QLPreviewView(frame: .zero, style: .normal) ?? QLPreviewView()
        view.autostarts = true
        view.previewItem = url as QLPreviewItem
        return view
    }

    func updateNSView(_ nsView: QLPreviewView, context: Context) {
        guard (nsView.previewItem as? URL) != url else { return }
        nsView.previewItem = url as QLPreviewItem
        nsView.refreshPreviewItem()
    }
}

/// Deliberately small: dimmed comments, one restrained tone for literals, weight
/// for keywords. Enough to read code by; not a syntax engine. Highlighting is
/// bounded — past the cap the text still renders, just without colour.
nonisolated enum SyntaxHighlighter {
    /// Tokenizing megabytes would cost more than the preview is worth — and every
    /// attribute run is work the text system has to do on the main thread.
    static let highlightLimit = 24_000

    private static let keywords: Set<String> = [
        "func", "let", "var", "if", "else", "for", "while", "return", "class", "struct",
        "enum", "import", "guard", "switch", "case", "def", "print", "public", "private",
        "static", "const", "function", "async", "await", "try", "catch", "throw", "new",
        "extension", "protocol", "init", "self", "this", "true", "false", "nil", "null",
    ]

    static func attributed(_ source: String, isCode: Bool) -> NSAttributedString {
        let font = isCode
            ? NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            : NSFont.systemFont(ofSize: 13)
        let base: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.labelColor,
        ]

        guard isCode, source.utf8.count <= highlightLimit else {
            return NSAttributedString(string: source, attributes: base)
        }

        let output = NSMutableAttributedString(string: source, attributes: base)
        let nsSource = source as NSString
        let boldFont = NSFont.monospacedSystemFont(ofSize: 12, weight: .semibold)

        nsSource.enumerateSubstrings(in: NSRange(location: 0, length: nsSource.length), options: .byLines) { line, lineRange, _, _ in
            guard let line else { return }
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("//") || trimmed.hasPrefix("#") || trimmed.hasPrefix("*") {
                output.addAttribute(.foregroundColor, value: NSColor.secondaryLabelColor, range: lineRange)
                return
            }

            let nsLine = line as NSString
            var index = 0
            while index < nsLine.length {
                let character = nsLine.character(at: index)
                let scalar = Character(UnicodeScalar(character) ?? " ")

                if scalar == "\"" {
                    var end = index + 1
                    while end < nsLine.length, nsLine.character(at: end) != character {
                        end += 1
                    }
                    end = min(end + 1, nsLine.length)
                    output.addAttribute(
                        .foregroundColor,
                        value: NSColor.controlAccentColor,
                        range: NSRange(location: lineRange.location + index, length: end - index)
                    )
                    index = end
                    continue
                }

                if scalar.isLetter || scalar == "_" || scalar.isNumber {
                    var end = index
                    while end < nsLine.length,
                          let next = UnicodeScalar(nsLine.character(at: end)).map(Character.init),
                          next.isLetter || next.isNumber || next == "_" {
                        end += 1
                    }
                    let word = nsLine.substring(with: NSRange(location: index, length: end - index))
                    let wordRange = NSRange(location: lineRange.location + index, length: end - index)
                    if keywords.contains(word) {
                        output.addAttribute(.font, value: boldFont, range: wordRange)
                    } else if word.allSatisfy(\.isNumber) {
                        output.addAttribute(.foregroundColor, value: NSColor.controlAccentColor, range: wordRange)
                    }
                    index = end
                    continue
                }

                index += 1
            }
        }
        return output
    }
}
