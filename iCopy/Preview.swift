//
//  Preview.swift
//  iCopy
//

import Foundation

/// A row preview should read like a sentence, not a diff. Raw clipboard text is
/// full of comment markers, rule lines (`====`, `____`), hard wraps, and
/// invisible characters — none of which say anything about the clip.
nonisolated enum PreviewText {
    private static let noiseScalars = Set<Character>("/*#=_-~+|>•·—–…")

    /// The first line that actually says something — collapsing a whole file into
    /// one run-on sentence reads worse than the file did.
    static func normalize(_ raw: String, limit: Int = 120) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in raw.unicodeScalars {
            switch scalar.value {
            case 0x200B...0x200F, 0xFEFF, 0x2060: // zero-width / bidi marks
                continue
            case 0x00...0x08, 0x0B, 0x0C, 0x0E...0x1F, 0x7F: // control chars
                continue
            default:
                scalars.append(scalar)
            }
        }

        let stripped = String(scalars)
        for rawLine in stripped.split(separator: "\n", omittingEmptySubsequences: true) {
            let line = clean(String(rawLine))
            guard !line.isEmpty else { continue }
            return truncate(line, limit: limit)
        }

        // Every line was noise (a rule, a bare comment marker, whitespace). Show
        // the raw content rather than an empty row — a blank row is a lie.
        let collapsed = stripped.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return collapsed.isEmpty ? "Whitespace" : truncate(collapsed, limit: limit)
    }

    /// Strips decorative rules (`====`, `////`), leading comment markers, and
    /// collapses inner whitespace runs.
    private static func clean(_ line: String) -> String {
        var trimmed = Substring(line)
        while let first = trimmed.first, noiseScalars.contains(first) || first.isWhitespace {
            trimmed = trimmed.dropFirst()
        }
        while let last = trimmed.last, noiseScalars.contains(last) || last.isWhitespace {
            trimmed = trimmed.dropLast()
        }
        return trimmed.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Cuts on a word boundary so previews never end mid-word.
    private static func truncate(_ text: String, limit: Int) -> String {
        guard text.count > limit else { return text }
        let clipped = text.prefix(limit)
        if let lastSpace = clipped.lastIndex(of: " "), clipped.distance(from: clipped.startIndex, to: lastSpace) > limit / 2 {
            return clipped[..<lastSpace] + "…"
        }
        return clipped + "…"
    }

    /// Humanized size, shown only when it actually tells the user something.
    static func sizeLabel(bytes: Int?) -> String? {
        guard let bytes, bytes >= 8_192 else { return nil }
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}
