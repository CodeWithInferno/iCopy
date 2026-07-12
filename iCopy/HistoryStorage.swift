//
//  HistoryStorage.swift
//  iCopy
//

import AppKit
import ImageIO
import os.log

nonisolated struct IngestedImage {
    let imageFileName: String
    let thumbFileName: String
    let pixelWidth: Int
    let pixelHeight: Int
    let byteCount: Int
}

/// Owns the on-disk layout under Application Support: `history.json`, original
/// images, downsampled thumbnails, and RTF sidecars. Thread-safe: directories are
/// immutable, FileManager and NSCache are safe for concurrent use.
nonisolated final class HistoryStorage: @unchecked Sendable {
    let rootDirectory: URL
    let imagesDirectory: URL
    let dataDirectory: URL
    let blobsDirectory: URL
    let historyURL: URL

    private let thumbnailCache = NSCache<NSString, NSImage>()
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "iCopy", category: "storage")

    init() {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fm.temporaryDirectory
        rootDirectory = appSupport.appendingPathComponent("iCopy", isDirectory: true)
        imagesDirectory = rootDirectory.appendingPathComponent("Images", isDirectory: true)
        dataDirectory = rootDirectory.appendingPathComponent("Data", isDirectory: true)
        blobsDirectory = rootDirectory.appendingPathComponent("Blobs", isDirectory: true)
        historyURL = rootDirectory.appendingPathComponent("history.json")

        try? fm.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        try? fm.createDirectory(at: dataDirectory, withIntermediateDirectories: true)
        try? fm.createDirectory(at: blobsDirectory, withIntermediateDirectories: true)

        thumbnailCache.countLimit = 100
    }

    // MARK: - History index

    func load() -> [ClipboardItem] {
        guard let data = try? Data(contentsOf: historyURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode([ClipboardItem].self, from: data)
        } catch {
            log.error("Failed to decode history: \(error.localizedDescription)")
            return []
        }
    }

    func save(_ items: [ClipboardItem]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            let data = try encoder.encode(items)
            try data.write(to: historyURL, options: .atomic)
        } catch {
            log.error("Failed to save history: \(error.localizedDescription)")
        }
    }

    // MARK: - Images

    /// Stores the original image (converted to PNG unless it already is one) plus a
    /// downsampled PNG thumbnail. Only the thumbnail is ever decoded for the UI.
    func ingestImage(data: Data, id: UUID) -> IngestedImage? {
        let pngData: Data
        if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) {
            pngData = data
        } else {
            guard let rep = NSBitmapImageRep(data: data),
                  let converted = rep.representation(using: .png, properties: [:]) else {
                log.error("Could not convert pasteboard image to PNG")
                return nil
            }
            pngData = converted
        }

        guard let (width, height) = Self.pixelSize(of: pngData),
              let thumbData = Self.makeThumbnail(from: pngData) else { return nil }

        let imageName = "\(id.uuidString).png"
        let thumbName = "\(id.uuidString).thumb.png"
        do {
            try pngData.write(to: imagesDirectory.appendingPathComponent(imageName), options: .atomic)
            try thumbData.write(to: imagesDirectory.appendingPathComponent(thumbName), options: .atomic)
        } catch {
            log.error("Failed to write image files: \(error.localizedDescription)")
            return nil
        }

        return IngestedImage(
            imageFileName: imageName,
            thumbFileName: thumbName,
            pixelWidth: width,
            pixelHeight: height,
            byteCount: pngData.count
        )
    }

    /// Adopts an image written by the pre-rewrite app in place, adding a thumbnail.
    func adoptLegacyImage(named fileName: String, id: UUID) -> IngestedImage? {
        let url = imagesDirectory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url),
              let (width, height) = Self.pixelSize(of: data),
              let thumbData = Self.makeThumbnail(from: data) else { return nil }

        let thumbName = "\(id.uuidString).thumb.png"
        do {
            try thumbData.write(to: imagesDirectory.appendingPathComponent(thumbName), options: .atomic)
        } catch {
            return nil
        }

        return IngestedImage(
            imageFileName: fileName,
            thumbFileName: thumbName,
            pixelWidth: width,
            pixelHeight: height,
            byteCount: data.count
        )
    }

    func imageData(named fileName: String) -> Data? {
        try? Data(contentsOf: imagesDirectory.appendingPathComponent(fileName))
    }

    func imageContentHash(named fileName: String) -> String? {
        imageData(named: fileName).map(sha256Hex)
    }

    func thumbnail(named fileName: String) -> NSImage? {
        if let cached = thumbnailCache.object(forKey: fileName as NSString) {
            return cached
        }
        let url = imagesDirectory.appendingPathComponent(fileName)
        guard let image = NSImage(contentsOf: url) else { return nil }
        thumbnailCache.setObject(image, forKey: fileName as NSString)
        return image
    }

    // MARK: - RTF sidecars

    func writeRTF(_ data: Data, id: UUID) -> String? {
        let name = "\(id.uuidString).rtf"
        do {
            try data.write(to: dataDirectory.appendingPathComponent(name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    func rtfData(named fileName: String) -> Data? {
        try? Data(contentsOf: dataDirectory.appendingPathComponent(fileName))
    }

    func writeHTML(_ data: Data, id: UUID) -> String? {
        let name = "\(id.uuidString).html"
        do {
            try data.write(to: dataDirectory.appendingPathComponent(name), options: .atomic)
            return name
        } catch {
            return nil
        }
    }

    func htmlData(named fileName: String) -> Data? {
        try? Data(contentsOf: dataDirectory.appendingPathComponent(fileName))
    }

    // MARK: - Large text blobs

    func writeBlob(_ data: Data, id: UUID) -> String? {
        let name = "\(id.uuidString).txt"
        do {
            try data.write(to: blobsDirectory.appendingPathComponent(name), options: .atomic)
            return name
        } catch {
            log.error("Failed to write blob: \(error.localizedDescription)")
            return nil
        }
    }

    func blobData(named fileName: String) -> Data? {
        try? Data(contentsOf: blobsDirectory.appendingPathComponent(fileName))
    }

    // MARK: - Deletion & cleanup

    func deleteAssets(of item: ClipboardItem) {
        let fm = FileManager.default
        if let name = item.imageFileName {
            try? fm.removeItem(at: imagesDirectory.appendingPathComponent(name))
        }
        if let name = item.thumbFileName {
            thumbnailCache.removeObject(forKey: name as NSString)
            try? fm.removeItem(at: imagesDirectory.appendingPathComponent(name))
        }
        if let name = item.rtfFileName {
            try? fm.removeItem(at: dataDirectory.appendingPathComponent(name))
        }
        if let name = item.htmlFileName {
            try? fm.removeItem(at: dataDirectory.appendingPathComponent(name))
        }
        if let name = item.blobFileName {
            try? fm.removeItem(at: blobsDirectory.appendingPathComponent(name))
        }
    }

    /// Removes files no longer referenced by any history item (e.g. after a crash
    /// between an image write and an index save).
    func removeOrphans(referencedBy items: [ClipboardItem]) {
        let fm = FileManager.default
        var valid = Set<String>()
        for item in items {
            if let n = item.imageFileName { valid.insert(n) }
            if let n = item.thumbFileName { valid.insert(n) }
            if let n = item.rtfFileName { valid.insert(n) }
            if let n = item.htmlFileName { valid.insert(n) }
            if let n = item.blobFileName { valid.insert(n) }
        }
        for directory in [imagesDirectory, dataDirectory, blobsDirectory] {
            guard let files = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else { continue }
            for url in files where !valid.contains(url.lastPathComponent) {
                try? fm.removeItem(at: url)
            }
        }
    }

    // MARK: - Downsampling

    static func pixelSize(of data: Data) -> (Int, Int)? {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, options),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, options) as? [CFString: Any],
              let width = props[kCGImagePropertyPixelWidth] as? Int,
              let height = props[kCGImagePropertyPixelHeight] as? Int else { return nil }
        return (width, height)
    }

    /// ImageIO thumbnailing decodes at reduced size — the full bitmap is never
    /// held in memory, which is what keeps large screenshots cheap.
    static func makeThumbnail(from data: Data, maxPixels: CGFloat = Limits.thumbnailMaxPixels) -> Data? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
        let thumbOptions = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ] as CFDictionary
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbOptions) else { return nil }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        return rep.representation(using: .png, properties: [:])
    }
}
