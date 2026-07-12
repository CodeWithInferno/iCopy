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
    var text: String
    var copiedAt: Date
    var isPinned: Bool
    let contentHash: String
    let sourceBundleID: String?
    let imageFileName: String?
    let thumbFileName: String?
    let rtfFileName: String?
    let pixelWidth: Int?
    let pixelHeight: Int?
    let byteCount: Int?
    let fileURLs: [String]?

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
        pixelWidth: Int? = nil,
        pixelHeight: Int? = nil,
        byteCount: Int? = nil,
        fileURLs: [String]? = nil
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
        self.pixelWidth = pixelWidth
        self.pixelHeight = pixelHeight
        self.byteCount = byteCount
        self.fileURLs = fileURLs
    }
}

extension ClipboardItem {
    var previewText: String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(280))
    }

    var detailText: String {
        switch kind {
        case .text:
            let count = text.count
            return count == 1 ? "1 character" : "\(count.formatted()) characters"
        case .link:
            return URL(string: text)?.host() ?? "Link"
        case .image:
            var parts: [String] = []
            if let w = pixelWidth, let h = pixelHeight {
                parts.append("\(w) × \(h)")
            }
            if let bytes = byteCount {
                parts.append(ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file))
            }
            return parts.isEmpty ? "Image" : parts.joined(separator: " · ")
        case .file:
            let count = fileURLs?.count ?? 0
            return count <= 1 ? "File" : "\(count) files"
        }
    }

    var iconName: String {
        switch kind {
        case .text: "text.alignleft"
        case .link: "link"
        case .image: "photo"
        case .file: "doc"
        }
    }

    var tint: Color {
        switch kind {
        case .text: .secondary
        case .link: .blue
        case .image: .purple
        case .file: .orange
        }
    }

    var matchesLinkOrText: String { text }
}
