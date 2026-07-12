//
//  Support.swift
//  iCopy
//

import AppKit
import CryptoKit

nonisolated enum SettingsKeys {
    static let maxItems = "maxItems"
    static let hotkeyEnabled = "hotkeyEnabled"
    static let autoPaste = "autoPaste"

    static let defaults: [String: Any] = [
        maxItems: 200,
        hotkeyEnabled: true,
        autoPaste: false,
    ]
}

nonisolated enum Limits {
    /// Copies larger than this are ignored rather than truncated, so a re-paste never corrupts data.
    static let maxTextLength = 1_000_000
    static let maxRTFBytes = 2_000_000
    static let thumbnailMaxPixels: CGFloat = 512
}

nonisolated extension NSPasteboard.PasteboardType {
    /// Password managers mark secrets with this type (nspasteboard.org convention).
    static let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    /// Content that other apps mark as not worth persisting.
    static let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")
}

nonisolated func sha256Hex(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

@MainActor
enum AppIconCache {
    private static var cache: [String: NSImage] = [:]

    static func icon(forBundleID bundleID: String?) -> NSImage? {
        guard let bundleID else { return nil }
        if let cached = cache[bundleID] {
            return cached.isValid ? cached : nil
        }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
            cache[bundleID] = NSImage()
            return nil
        }
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        icon.size = NSSize(width: 32, height: 32)
        cache[bundleID] = icon
        return icon
    }
}
