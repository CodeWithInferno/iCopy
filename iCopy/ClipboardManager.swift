//
//  ClipboardManager.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import AppKit
import SwiftUI
import Combine

class ClipboardManager: ObservableObject {
    @Published private(set) var history: [ClipboardItem] = []
    
    private var lastChangeCount: Int = 0
    private var timer: Timer?
    private let maxHistoryItems = 50
    private let storageKey = "clipboardHistory"
    private let imagesDirectory: URL
    
    // Screenshot monitoring
    private var screenshotQuery: NSMetadataQuery?
    private var lastProcessedScreenshots: Set<String> = []
    
    init() {
        // Setup persistent image storage directory
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        imagesDirectory = appSupport.appendingPathComponent("iCopy/Images")
        
        print("🚀 ClipboardManager initializing...")
        print("📁 Images directory: \(imagesDirectory.path)")
        
        // Create directory if it doesn't exist
        do {
            try fileManager.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
            print("✅ Images directory ready")
        } catch {
            print("❌ Failed to create images directory: \(error)")
        }
        
        loadHistory()
        print("📚 Loaded \(history.count) items from history")
        
        startMonitoring()
        print("👀 Clipboard monitoring started")
        
        // Screenshot monitoring disabled due to sandbox restrictions
        // Use ⌘⌃⇧4 (Command+Control+Shift+4) to capture screenshots directly to clipboard
        print("💡 Tip: Use ⌘⌃⇧4 to capture screenshots directly to clipboard")
    }
    
    // MARK: - Screenshot Monitoring
    
    private func startScreenshotMonitoring() {
        print("📸 Setting up screenshot monitoring...")
        
        // Method 1: Listen for screenshot system notifications
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleScreenshotNotification(_:)),
            name: NSNotification.Name("com.apple.screencapture.png"),
            object: nil
        )
        
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handleScreenshotNotification(_:)),
            name: NSNotification.Name("com.apple.screencapture.complete"),
            object: nil
        )
        
        print("✅ Listening for screenshot system notifications")
        
        // Method 2: Monitor the ACTUAL locations where screenshots appear
        startFileSystemMonitoring()
    }
    
    @objc private func handleScreenshotNotification(_ notification: Notification) {
        print("📸 Screenshot notification received: \(notification.name.rawValue)")
        print("   User info: \(notification.userInfo ?? [:])")
        
        // Wait a moment for file to be written
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.findLatestScreenshot()
        }
    }
    
    private func startFileSystemMonitoring() {
        // Monitor BOTH the tmp directory AND Desktop
        let tmpDir = NSTemporaryDirectory()
        let userTmp = "/private/tmp"
        let systemTmp = "/tmp"
        let desktop = NSHomeDirectory() + "/Desktop"
        
        print("📁 Monitoring screenshot locations:")
        print("   - \(tmpDir)")
        print("   - \(userTmp)")
        print("   - \(systemTmp)")
        print("   - \(desktop)")
        
        // Create metadata query for recent PNG files
        screenshotQuery = NSMetadataQuery()
        
        // Look for PNG files created in the last 10 seconds
        let predicate = NSPredicate(
            format: "kMDItemContentType == 'public.png' AND kMDItemFSCreationDate >= %@",
            Date().addingTimeInterval(-10) as NSDate
        )
        screenshotQuery?.predicate = predicate
        
        // Search in common screenshot locations
        screenshotQuery?.searchScopes = [
            NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope,
            tmpDir,
            desktop
        ]
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenshotQueryUpdated(_:)),
            name: .NSMetadataQueryDidUpdate,
            object: screenshotQuery
        )
        
        screenshotQuery?.start()
        print("✅ File system monitoring active")
    }
    
    @objc private func screenshotQueryUpdated(_ notification: Notification) {
        guard let query = notification.object as? NSMetadataQuery else { return }
        
        query.disableUpdates()
        
        for i in 0..<query.resultCount {
            guard let item = query.result(at: i) as? NSMetadataItem,
                  let path = item.value(forAttribute: NSMetadataItemPathKey) as? String else {
                continue
            }
            
            let fileURL = URL(fileURLWithPath: path)
            let fileName = fileURL.lastPathComponent
            
            // Only screenshots
            guard fileName.contains("Screenshot") || fileName.contains("screen shot") else {
                continue
            }
            
            // Skip if already processed
            guard !lastProcessedScreenshots.contains(fileName) else { continue }
            
            // Check file age
            if let creationDate = item.value(forAttribute: NSMetadataItemFSCreationDateKey) as? Date {
                let age = Date().timeIntervalSince(creationDate)
                guard age < 10 else { continue }
                
                print("📸 Found screenshot via file system: \(fileName)")
                print("   Location: \(path)")
                loadScreenshotFromPath(path)
            }
        }
        
        query.enableUpdates()
    }
    
    private func findLatestScreenshot() {
        print("🔍 Searching for latest screenshot...")
        
        // Check multiple possible locations
        let locations = [
            NSTemporaryDirectory(),
            "/tmp",
            "/private/tmp",
            NSHomeDirectory() + "/Desktop",
            NSHomeDirectory() + "/Downloads"
        ]
        
        var allRecentFiles: [(url: URL, date: Date)] = []
        
        for location in locations {
            let locationURL = URL(fileURLWithPath: location)
            
            guard let files = try? FileManager.default.contentsOfDirectory(
                at: locationURL,
                includingPropertiesForKeys: [.creationDateKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }
            
            for file in files {
                // Check if it's a PNG screenshot
                guard file.pathExtension.lowercased() == "png",
                      file.lastPathComponent.contains("Screenshot") || file.lastPathComponent.contains("screen shot") else {
                    continue
                }
                
                // Check creation date
                if let creationDate = try? file.resourceValues(forKeys: [.creationDateKey]).creationDate {
                    let age = Date().timeIntervalSince(creationDate)
                    if age < 5 {
                        print("   Found recent file: \(file.lastPathComponent) (age: \(String(format: "%.1f", age))s)")
                        allRecentFiles.append((file, creationDate))
                    }
                }
            }
        }
        
        // Sort by date, newest first
        let sorted = allRecentFiles.sorted { $0.date > $1.date }
        
        if let newest = sorted.first {
            print("📸 Latest screenshot: \(newest.url.lastPathComponent)")
            print("   Location: \(newest.url.path)")
            loadScreenshotFromPath(newest.url.path)
        } else {
            print("❌ No recent screenshots found")
        }
    }
    
    private func loadScreenshotFromPath(_ path: String) {
        let fileURL = URL(fileURLWithPath: path)
        let fileName = fileURL.lastPathComponent
        
        // Skip if already processed
        guard !lastProcessedScreenshots.contains(fileName) else {
            print("   ⏭️ Already processed")
            return
        }
        
        if let image = NSImage(contentsOf: fileURL) {
            print("✅ Loaded screenshot: \(fileName)")
            print("   Size: \(image.size)")
            addImageToHistory(image: image)
            lastProcessedScreenshots.insert(fileName)
            
            // Clean up old entries
            if lastProcessedScreenshots.count > 20 {
                lastProcessedScreenshots.removeFirst()
            }
        } else {
            print("❌ Failed to load image from: \(path)")
        }
    }
    
    func startMonitoring() {
        lastChangeCount = NSPasteboard.general.changeCount
        print("👀 Starting clipboard monitoring. Initial change count: \(lastChangeCount)")
        
        // Check clipboard every 0.5 seconds on the main run loop
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
        
        // Ensure timer runs in all run loop modes
        RunLoop.main.add(timer!, forMode: .common)
        
        print("⏱️ Timer scheduled (checking every 0.5s)")
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
        screenshotQuery?.stop()
        screenshotQuery = nil
        print("🛑 Monitoring stopped")
    }
    
    private func checkClipboard() {
        let pasteboard = NSPasteboard.general
        
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount
        
        print("📋 Clipboard changed! Change count: \(pasteboard.changeCount)")
        print("📋 Available types: \(pasteboard.types?.map { $0.rawValue } ?? [])")
        
        // **PRIORITY 1: Check for actual IMAGE DATA in clipboard first**
        // This works even with sandbox - when you take screenshot with ⌘⌃⇧4 or copy image
        if let tiffData = pasteboard.data(forType: .tiff) {
            if let image = NSImage(data: tiffData) {
                print("✅ Found image via TIFF data")
                addImageToHistory(image: image)
                return
            }
        }
        
        if let pngData = pasteboard.data(forType: .png) {
            if let image = NSImage(data: pngData) {
                print("✅ Found image via PNG data")
                addImageToHistory(image: image)
                return
            }
        }
        
        // Try NSImage initializer
        if let image = NSImage(pasteboard: pasteboard) {
            print("✅ Found image via NSImage(pasteboard:)")
            addImageToHistory(image: image)
            return
        }
        
        // Check for file URLs
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] {
            print("🔗 Found \(urls.count) file URL(s)")
            
            for url in urls where url.isFileURL {
                let ext = url.pathExtension.lowercased()
                let imageExtensions = ["png", "jpg", "jpeg", "gif", "tiff", "tif", "heic", "heif", "bmp"]
                
                if imageExtensions.contains(ext) {
                    print("📸 Image file: \(url.lastPathComponent)")
                    
                    if let image = NSImage(contentsOf: url) {
                        print("✅ Loaded image from file URL")
                        addImageToHistory(image: image)
                        return
                    }
                }
            }
        }
        
        // Get text content
        if let string = pasteboard.string(forType: .string), !string.isEmpty {
            // Skip screenshot file paths
            if string.contains("Screenshot") && (string.hasSuffix(".png") || string.contains("Desktop") || string.starts(with: "file://")) {
                print("⏭️ Skipping screenshot file path: \(string.prefix(50))")
                return
            }
            print("📝 Found text: \(string.prefix(50))")
            addToHistory(content: string, type: .text)
        }
    }
    
    private func addToHistory(content: String, type: ClipboardItem.ItemType) {
        let newItem = ClipboardItem(content: content, date: Date(), type: type)
        
        // Don't add duplicates that are already at the top
        if let first = history.first, first.content == content {
            return
        }
        
        // Remove older duplicate if exists
        history.removeAll { $0.content == content }
        
        // Add to beginning
        history.insert(newItem, at: 0)
        
        // Limit history size
        if history.count > maxHistoryItems {
            history = Array(history.prefix(maxHistoryItems))
        }
        
        // Save to persistent storage
        saveHistory()
    }
    
    private func addImageToHistory(image: NSImage) {
        // Generate unique filename
        let timestamp = Date().timeIntervalSince1970
        let fileName = "image_\(timestamp).png"
        let fileURL = imagesDirectory.appendingPathComponent(fileName)
        
        // Save image to disk
        guard let tiffData = image.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
            print("Failed to convert image to PNG")
            return
        }
        
        do {
            try pngData.write(to: fileURL)
            print("Image saved to: \(fileURL.path)")
        } catch {
            print("Failed to save image: \(error)")
            return
        }
        
        // Get image dimensions for display
        let size = image.size
        let content = "Image (\(Int(size.width)) × \(Int(size.height)))"
        
        let newItem = ClipboardItem(
            content: content,
            date: Date(),
            type: .image,
            imageFileName: fileName
        )
        
        // Add to beginning
        history.insert(newItem, at: 0)
        
        // Limit history size and clean up old images
        if history.count > maxHistoryItems {
            let itemsToRemove = history[maxHistoryItems...]
            for item in itemsToRemove {
                if item.type == .image, let fileName = item.imageFileName {
                    let fileURL = imagesDirectory.appendingPathComponent(fileName)
                    try? FileManager.default.removeItem(at: fileURL)
                }
            }
            history = Array(history.prefix(maxHistoryItems))
        }
        
        // Save to persistent storage
        saveHistory()
    }
    
    func copyToClipboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        
        // Handle different types
        switch item.type {
        case .text, .url:
            pasteboard.setString(item.content, forType: .string)
            
        case .image:
            if let image = item.image {
                pasteboard.writeObjects([image])
            } else {
                print("Failed to load image from storage")
                return
            }
        }
        
        // Update the change count so we don't re-add this item
        lastChangeCount = pasteboard.changeCount
        
        // Move this item to the top of history
        if let index = history.firstIndex(where: { $0.id == item.id }) {
            let item = history.remove(at: index)
            history.insert(item, at: 0)
        }
        
        saveHistory()
    }
    
    func clearHistory() {
        // Delete all stored images
        for item in history where item.type == .image {
            if let fileName = item.imageFileName {
                let fileURL = imagesDirectory.appendingPathComponent(fileName)
                try? FileManager.default.removeItem(at: fileURL)
            }
        }
        
        history.removeAll()
        saveHistory()
    }
    
    // MARK: - Public paste method
    func simulatePaste() {
        // Create Cmd+V key event
        let source = CGEventSource(stateID: .hidSystemState)
        
        // Key down for Cmd+V
        let keyVDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) // V key
        keyVDown?.flags = .maskCommand
        
        // Key up for Cmd+V
        let keyVUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        keyVUp?.flags = .maskCommand
        
        // Post the events
        keyVDown?.post(tap: .cghidEventTap)
        keyVUp?.post(tap: .cghidEventTap)
    }
    
    // MARK: - Persistence
    
    private func saveHistory() {
        let encoder = JSONEncoder()
        let items = Array(history.prefix(maxHistoryItems))
        
        if let encoded = try? encoder.encode(items) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    private func loadHistory() {
        guard let savedData = UserDefaults.standard.data(forKey: storageKey) else {
            return
        }
        
        let decoder = JSONDecoder()
        if let decoded = try? decoder.decode([ClipboardItem].self, from: savedData) {
            // Clean up any orphaned images (images in storage but not in history)
            cleanupOrphanedImages(validItems: decoded)
            history = decoded
        }
    }
    
    private func cleanupOrphanedImages(validItems: [ClipboardItem]) {
        let fileManager = FileManager.default
        guard let files = try? fileManager.contentsOfDirectory(at: imagesDirectory, includingPropertiesForKeys: nil) else {
            return
        }
        
        // Get all valid image filenames from history
        let validFileNames = Set(validItems.compactMap { $0.imageFileName })
        
        // Delete files that aren't in the history
        for fileURL in files {
            let fileName = fileURL.lastPathComponent
            if !validFileNames.contains(fileName) {
                try? fileManager.removeItem(at: fileURL)
                print("Cleaned up orphaned image: \(fileName)")
            }
        }
    }
    
    deinit {
        stopMonitoring()
    }
}
