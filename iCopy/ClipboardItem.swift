//
//  ClipboardItem.swift
//  iCopy
//

import Foundation
import SwiftUI

nonisolated struct ClipboardItem: Identifiable, Codable, Equatable {
    enum Kind: String, Codable {
        case text
        case link
        case image
        case file
    }

    let id: UUID
    let kind: Kind
    /// Body for inline text; preview-only for blob/stub items; masked label for secrets.
    var text: String
    var copiedAt: Date
    var isPinned: Bool
    let contentHash: String
    let sourceBundleID: String?
    let imageFileName: String?
    let thumbFileName: String?
    let rtfFileName: String?
    let htmlFileName: String?
    /// Full body on disk when larger than the inline limit.
    let blobFileName: String?
    /// True when the body was too large to store — row exists, content honestly absent (§4.5).
    let isStub: Bool?
    let pixelWidth: Int?
    let pixelHeight: Int?
    let byteCount: Int?
    let fileURLs: [String]?
    // Content flags captured for paste-time format decisions (§3.5).
    let singleLineFlag: Bool?
    let codeFlag: Bool?
    let structureFlag: Bool?
    // Secret lifecycle (§2.5). Plaintext lives only in the Keychain.
    let isSecret: Bool?
    let keychainAccount: String?
    var expiresAt: Date?
    let isSoftSecret: Bool?

    init(
        id: UUID = UUID(),
        kind: Kind,
        text: String,
        copiedAt: Date = .now,
        isPinned: Bool = false,
        contentHash: String,
        sourceBundleID: String? = nil,
        imageFileName: String? = nil,
        thumbFileName: String? = nil,
        rtfFileName: String? = nil,
        htmlFileName: String? = nil,
        blobFileName: String? = nil,
        isStub: Bool? = nil,
        pixelWidth: Int? = nil,
        pixelHeight: Int? = nil,
        byteCount: Int? = nil,
        fileURLs: [String]? = nil,
        singleLineFlag: Bool? = nil,
        codeFlag: Bool? = nil,
        structureFlag: Bool? = nil,
        isSecret: Bool? = nil,
        keychainAccount: String? = nil,
        expiresAt: Date? = nil,
        isSoftSecret: Bool? = nil
    ) {
        self.id = id
        self.kind = kind
        self.text = text
        self.copiedAt = copiedAt
        self.isPinned = isPinned
        self.contentHash = contentHash
        self.sourceBundleID = sourceBundleID
        self.imageFileName = imageFileName
        self.thumbFileName = thumbFileName
        self.rtfFileName = rtfFileName
        self.htmlFileName = htmlFileName
        self.blobFileName = blobFileName
        self.isStub = isStub
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.byteCount = byteCount
        self.fileURLs = fileURLs
        self.singleLineFlag = singleLineFlag
        self.codeFlag = codeFlag
        self.structureFlag = structureFlag
        self.isSecret = isSecret
        self.keychainAccount = keychainAccount
        self.expiresAt = expiresAt
        self.isSoftSecret = isSoftSecret
    }
}

nonisolated extension ClipboardItem {
    var secret: Bool { isSecret ?? false }
    var stub: Bool { isStub ?? false }
    var singleLine: Bool { singleLineFlag ?? false }
    var codeLike: Bool { codeFlag ?? false }
    var structured: Bool { structureFlag ?? false }
    var hasRich: Bool { rtfFileName != nil || htmlFileName != nil }
    var large: Bool { blobFileName != nil }

    var previewText: String {
        if secret { return "••••••••••" }
        if kind == .link { return text.trimmingCharacters(in: .whitespacesAndNewlines) }
        return PreviewText.normalize(text)
    }

    /// Trailing metadata after the timestamp — omitted entirely when it would
    /// only restate what the preview already shows.
    var detailText: String? {
        if secret { return text }
        if stub {
            let size = byteCount.map { ByteCountFormatter.string(fromByteCount: Int64($0), countStyle: .file) } ?? "large"
            return "\(size) — too large to store"
        }
        switch kind {
        case .text:
            return PreviewText.sizeLabel(bytes: byteCount)
        case .link:
            // The URL is already the preview — repeating its host is noise.
            return nil
        case .image:
            if let w = pixelWidth, let h = pixelHeight { return "\(w) × \(h)" }
            return "Image"
        case .file:
            let count = fileURLs?.count ?? 0
            return count <= 1 ? nil : "\(count) files"
        }
    }

    var pixelSize: (width: Int, height: Int)? {
        guard let pixelWidth, let pixelHeight else { return nil }
        return (pixelWidth, pixelHeight)
    }

    var iconName: String {
        if secret { return "lock" }
        if stub { return "exclamationmark.triangle" }
        switch kind {
        case .text: return codeLike ? "chevron.left.forwardslash.chevron.right" : "text.alignleft"
        case .link: return "link"
        case .image: return "photo"
        case .file: return "doc"
        }
    }
}
