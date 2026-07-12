//
//  AppDelegate.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import AppKit
import SwiftUI

// Custom panel that can become key even when borderless
class KeyablePanel: NSPanel {
    var viewModel: ClipboardHistoryViewModel?
    
    override var canBecomeKey: Bool {
        return true
    }
    
    override var canBecomeMain: Bool {
        return true
    }
    
    // Make panel draggable by any part of it
    override var isMovableByWindowBackground: Bool {
        get { return true }
        set { }
    }
    
    override var acceptsFirstResponder: Bool {
        return true
    }
    
    override func becomeFirstResponder() -> Bool {
        return true
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var clipboardManager: ClipboardManager!
    var globalKeyMonitor: Any?  // Global keyboard event monitor
    var clickMonitor: Any?      // Click outside monitor
    var floatingPanel: KeyablePanel?
    var previousActiveApp: NSRunningApplication?  // Remember the app that was active before
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar app - no Dock icon
        NSApp.setActivationPolicy(.accessory)
        
        // Create clipboard manager
        clipboardManager = ClipboardManager()
        
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Clipboard History")
            button.action = #selector(statusBarButtonClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.target = self
        }
        
        // Create menu
        setupMenu()
        
        // Register global hotkey (Command + Shift + V)
        setupGlobalHotkey()
        
        // Request accessibility permissions
        checkAccessibilityPermissions()
        
        // Monitor for app deactivation
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeAppChanged),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }
    
    func checkAccessibilityPermissions() {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let accessEnabled = AXIsProcessTrustedWithOptions(options)
        
        if !accessEnabled {
            print("⚠️ Accessibility permissions needed for global hotkey!")
            print("Go to System Settings > Privacy & Security > Accessibility")
        }
    }
    
    func setupMenu() {
        let menu = NSMenu()
        
        // Open history item
        let openItem = NSMenuItem(title: "Open Clipboard History", action: #selector(togglePanel), keyEquivalent: "")
        openItem.target = self
        menu.addItem(openItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Enable screenshot detection
        let screenshotItem = NSMenuItem(title: "Enable Screenshot Detection", action: #selector(enableScreenshotDetection), keyEquivalent: "")
        screenshotItem.target = self
        menu.addItem(screenshotItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Clear history
        let clearItem = NSMenuItem(title: "Clear History", action: #selector(clearHistory), keyEquivalent: "")
        clearItem.target = self
        menu.addItem(clearItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        let quitItem = NSMenuItem(title: "Quit iCopy", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)
        
        statusItem.menu = menu
    }
    
    @objc func enableScreenshotDetection() {
        let alert = NSAlert()
        alert.messageText = "Enable Screenshot Detection"
        alert.informativeText = "This will change your macOS setting so that normal screenshots (⌘⇧4) are copied to clipboard instead of saved as files.\n\nThis allows iCopy to detect them automatically.\n\nYou can revert this later if needed."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Enable")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Show Instructions")
        
        let response = alert.runModal()
        
        if response == .alertFirstButtonReturn {
            // Enable it
            let task = Process()
            task.launchPath = "/usr/bin/defaults"
            task.arguments = ["write", "com.apple.screencapture", "target", "clipboard"]
            
            do {
                try task.run()
                task.waitUntilExit()
                
                // Kill SystemUIServer to apply changes
                let killTask = Process()
                killTask.launchPath = "/usr/bin/killall"
                killTask.arguments = ["SystemUIServer"]
                try killTask.run()
                
                let successAlert = NSAlert()
                successAlert.messageText = "Screenshot Detection Enabled! ✅"
                successAlert.informativeText = "Normal screenshots (⌘⇧4) will now be copied to clipboard and detected by iCopy automatically.\n\nTry it now!"
                successAlert.alertStyle = .informational
                successAlert.runModal()
                
                print("✅ Screenshot clipboard mode enabled")
            } catch {
                let errorAlert = NSAlert()
                errorAlert.messageText = "Failed to Enable"
                errorAlert.informativeText = "Error: \(error.localizedDescription)\n\nYou can manually run this in Terminal:\ndefaults write com.apple.screencapture target clipboard\nkillall SystemUIServer"
                errorAlert.alertStyle = .warning
                errorAlert.runModal()
            }
        } else if response == .alertThirdButtonReturn {
            // Show instructions
            showScreenshotInstructions()
        }
    }
    
    func showScreenshotInstructions() {
        let alert = NSAlert()
        alert.messageText = "Screenshot Detection Setup"
        alert.informativeText = """
        There are 3 ways to make screenshots work with iCopy:
        
        METHOD 1: Enable Automatic Detection (Recommended)
        • Click "Enable Screenshot Detection" in the menu
        • This changes macOS to save screenshots to clipboard
        • Normal ⌘⇧4 will work automatically
        
        METHOD 2: Use Control Key
        • Press ⌘⌃⇧4 (add Control key)
        • This copies screenshot to clipboard directly
        • Works without changing settings
        
        METHOD 3: Manual Terminal Command
        • Open Terminal and run:
          defaults write com.apple.screencapture target clipboard
          killall SystemUIServer
        
        To Revert:
        • Run in Terminal:
          defaults write com.apple.screencapture target file
          killall SystemUIServer
        """
        alert.alertStyle = .informational
        alert.runModal()
    }
    
    @objc func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear Clipboard History?"
        alert.informativeText = "This will delete all saved clipboard items including images. This cannot be undone."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            clipboardManager.clearHistory()
            print("🗑️ History cleared")
        }
    }
    
    @objc func statusBarButtonClicked() {
        guard let event = NSApp.currentEvent else {
            togglePanel()
            return
        }
        
        // Right-click shows menu, left-click opens panel
        if event.type == .rightMouseUp {
            statusItem.button?.performClick(nil)
            // Menu will show automatically
        } else {
            togglePanel()
        }
    }
    
    @objc func activeAppChanged(_ notification: Notification) {
        // Don't close panel if we're the one that just activated
        guard let activeApp = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
            return
        }
        
        // Only close if it's NOT our app that became active
        if activeApp.bundleIdentifier != Bundle.main.bundleIdentifier {
            if floatingPanel?.isVisible == true {
                print("🔴 Closing panel - app switched to: \(activeApp.localizedName ?? "unknown")")
                closePanel()
            }
        }
    }
    
    @objc func togglePanel() {
        if let panel = floatingPanel, panel.isVisible {
            closePanel()
        } else {
            showPanel()
        }
    }
    
    func showPanel() {
        print("🔵 showPanel called")
        
        // Remember which app was active before we show the panel
        previousActiveApp = NSWorkspace.shared.frontmostApplication
        print("🟡 Previous app: \(previousActiveApp?.localizedName ?? "unknown")")
        
        // Always recreate the panel to ensure it shows properly
        if floatingPanel != nil {
            floatingPanel?.close()
            floatingPanel = nil
        }
        
        let panel = KeyablePanel(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 500),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        panel.isFloatingPanel = true
        panel.level = .popUpMenu  // Higher than statusBar so it's above everything
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.worksWhenModal = true
        
        // Create ViewModel first (this is the KEY - it's a class reference!)
        let viewModel = ClipboardHistoryViewModel()
        panel.viewModel = viewModel
        
        let contentView = ClipboardHistoryView(
            clipboardManager: clipboardManager,
            viewModel: viewModel,
            onItemSelected: { [weak self] item in
                self?.pasteItem(item)
            },
            onClose: { [weak self] in
                self?.closePanel()
            }
        )
        
        let hostingView = NSHostingView(rootView: contentView)
        panel.contentView = hostingView
        
        floatingPanel = panel
        
        // Center panel on screen
        if let screen = NSScreen.main {
            let screenRect = screen.visibleFrame
            let panelRect = panel.frame
            let x = screenRect.midX - panelRect.width / 2
            let y = screenRect.midY - panelRect.height / 2
            panel.setFrame(NSRect(x: x, y: y, width: panelRect.width, height: panelRect.height), display: true)
            print("🟢 Panel centered at: \(x), \(y)")
        }
        
        // Show panel WITHOUT activating our app
        panel.orderFrontRegardless()
        
        // Start intercepting ALL keyboard events globally
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.startGlobalKeyboardInterception()
            self?.startClickMonitoring()
            print("🟢 Global keyboard interception active")
        }
    }
    
    func pasteItem(_ item: ClipboardItem) {
        print("🟣 Pasting item, will activate: \(previousActiveApp?.localizedName ?? "unknown")")
        
        // Close panel first
        closePanel()
        
        // Copy to clipboard
        clipboardManager.copyToClipboard(item)
        
        // Activate the previous app
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.previousActiveApp?.activate(options: .activateIgnoringOtherApps)
            
            // Wait a bit more, then paste
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self?.clipboardManager.simulatePaste()
            }
        }
    }
    
    func closePanel() {
        print("🔴 closePanel called")
        stopGlobalKeyboardInterception()
        stopClickMonitoring()
        floatingPanel?.orderOut(nil)
    }
    
    // MARK: - Global Keyboard Interception
    
    /// This intercepts ALL keyboard events system-wide when the overlay is visible
    private func startGlobalKeyboardInterception() {
        // Monitor ALL key events globally - this captures everything before any app sees it
        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self,
                  let panel = self.floatingPanel,
                  panel.isVisible else { return }
            
            self.handleKeyEvent(event)
        }
        
        // Also add a local monitor to catch events when we ARE the active app
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self = self,
                  let panel = self.floatingPanel,
                  panel.isVisible else { return event }
            
            // If we handle it, return nil to consume the event
            if self.handleKeyEvent(event) {
                return nil
            }
            return event
        }
    }
    
    /// Handle key events for the overlay - returns true if handled
    @discardableResult
    private func handleKeyEvent(_ event: NSEvent) -> Bool {
        guard let panel = floatingPanel,
              panel.isVisible,
              let viewModel = panel.viewModel else {
            print("❌ handleKeyEvent: panel or viewModel is nil")
            return false
        }
        
        let keyCode = Int(event.keyCode)
        
        Task { @MainActor in
            switch keyCode {
            case 125: // Down arrow
                print("⬇️ Down arrow - selecting next")
                viewModel.selectNext()
                
            case 126: // Up arrow
                print("⬆️ Up arrow - selecting previous")
                viewModel.selectPrevious()
                
            case 36: // Return/Enter
                print("↩️ Return - selecting item")
                if let selected = viewModel.selectedItem {
                    pasteItem(selected)
                }
                
            case 49: // Space bar
                print("␣ Space - preview image")
                if let selected = viewModel.selectedItem, selected.type == .image {
                    showQuickLookPreview(for: selected)
                }
                
            case 53: // Escape
                print("⎋ Escape - closing panel")
                closePanel()
                
            default:
                break
            }
        }
        
        return keyCode == 125 || keyCode == 126 || keyCode == 36 || keyCode == 49 || keyCode == 53
    }
    
    // MARK: - Quick Look Preview
    
    private func showQuickLookPreview(for item: ClipboardItem) {
        guard item.type == .image, let fileName = item.imageFileName else { return }
        
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            print("❌ Can't get app support directory")
            return
        }
        
        let imagesDirectory = appSupport.appendingPathComponent("iCopy/Images")
        let imageURL = imagesDirectory.appendingPathComponent(fileName)
        
        guard fileManager.fileExists(atPath: imageURL.path) else {
            print("❌ Image file not found: \(imageURL.path)")
            return
        }
        
        print("✅ Opening Quick Look for: \(fileName)")
        
        // Use Quick Look to preview the file
        NSWorkspace.shared.open(imageURL)
    }
    
    private func stopGlobalKeyboardInterception() {
        if let monitor = globalKeyMonitor {
            NSEvent.removeMonitor(monitor)
            globalKeyMonitor = nil
        }
    }
    
    // MARK: - Click Monitoring
    
    private func startClickMonitoring() {
        // Monitor for clicks outside the panel
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            self?.handleOutsideClick(event)
        }
    }
    
    private func stopClickMonitoring() {
        if let monitor = clickMonitor {
            NSEvent.removeMonitor(monitor)
            clickMonitor = nil
        }
    }
    
    private func handleOutsideClick(_ event: NSEvent) {
        guard let panel = floatingPanel, panel.isVisible else { return }
        
        // Get click location in screen coordinates
        let clickLocation = NSEvent.mouseLocation
        
        // Check if click is outside the panel
        if !panel.frame.contains(clickLocation) {
            closePanel()
        }
    }
    
    func setupGlobalHotkey() {
        // Monitor global key events for the hotkey
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Check for Command+Shift+V (keyCode 9 is 'V')
            if event.modifierFlags.contains([.command, .shift]) && event.keyCode == 9 {
                DispatchQueue.main.async {
                    self?.togglePanel()
                }
            }
        }
        
        // Also monitor local events (when app is focused)
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains([.command, .shift]) && event.keyCode == 9 {
                DispatchQueue.main.async {
                    self?.togglePanel()
                }
                return nil
            }
            return event
        }
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        stopGlobalKeyboardInterception()
        stopClickMonitoring()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
}

