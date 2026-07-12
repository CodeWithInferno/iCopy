# iCopy 📋

> A powerful, open-source clipboard manager for macOS with image support, keyboard shortcuts, and smart features.

![macOS](https://img.shields.io/badge/macOS-13.0+-blue.svg)
![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg)
![License](https://img.shields.io/badge/license-MIT-green.svg)

## ✨ Features

### Current Features

- 🎯 **Global Hotkey** - Access with ⌘⇧V from anywhere
- 📸 **Screenshot Support** - Automatically capture and store screenshots
- 🖼️ **Image Thumbnails** - Beautiful 60×60 previews with Quick Look
- 👁️ **Native Preview** - Press Space to preview images in macOS Preview
- ⌨️ **Keyboard Navigation** - Arrow keys, Enter, Space, Escape
- 🔍 **Search** - Instant search through clipboard history
- 💾 **Persistent Storage** - History survives app restarts
- 🎨 **Beautiful UI** - Native macOS design with SwiftUI
- 📋 **Menu Bar App** - Quick access from menu bar
- 🚀 **One-Click Setup** - Easy screenshot detection configuration

## 🎬 Quick Start

### Requirements

- macOS 13.0 or later
- Xcode 15.0 or later

### Installation

1. Clone the repository:
```bash
git clone https://github.com/YOUR_USERNAME/iCopy.git
cd iCopy
```

2. Open in Xcode:
```bash
open iCopy.xcodeproj
```

3. Build and run (⌘R)

### First Run Setup

1. **Grant Accessibility Permissions**
   - System Settings → Privacy & Security → Accessibility
   - Enable iCopy

2. **Enable Screenshot Detection** (Optional but recommended)
   - Right-click iCopy menu bar icon
   - Click "Enable Screenshot Detection"
   - Click "Enable"
   
   OR run in Terminal:
   ```bash
   defaults write com.apple.screencapture target clipboard
   killall SystemUIServer
   ```

## 🎯 Usage

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| ⌘⇧V | Open clipboard history |
| ↑ ↓ | Navigate items |
| Space | Preview image (opens in Preview.app) |
| Enter | Copy & paste selected item |
| Esc | Close window |
| ⌘Q | Quit iCopy |

### Taking Screenshots

**Method 1: Use Control Key** (Works immediately)
```
⌘⌃⇧3  Full screen → clipboard
⌘⌃⇧4  Selection → clipboard
⌘⌃⇧4 + Space  Window → clipboard
```

**Method 2: Normal Screenshots** (After one-time setup)
```
⌘⇧3  Full screen
⌘⇧4  Selection
⌘⇧4 + Space  Window
```

### Menu Bar Options

Right-click the menu bar icon for:
- Open Clipboard History
- Enable Screenshot Detection
- Clear History
- Quit iCopy

## 📁 Project Structure

```
iCopy/
├── AppDelegate.swift           # App lifecycle & keyboard handling
├── ClipboardManager.swift      # Core clipboard monitoring & storage
├── ClipboardItem.swift         # Data model
├── ClipboardHistoryView.swift  # Main UI
├── ClipboardHistoryViewModel.swift  # View logic
├── ContentView.swift           # Root view
└── Assets.xcassets/           # App icons & images
```

## 🏗️ Architecture

### Key Components

**ClipboardManager**
- Monitors clipboard every 0.5 seconds
- Detects text and images
- Saves images to `~/Library/Application Support/iCopy/Images/`
- Persists history to UserDefaults
- Max 50 items in history

**ClipboardHistoryView**
- SwiftUI-based UI
- Search, filter, and navigate items
- Image thumbnails with Quick Look preview
- Keyboard navigation

**AppDelegate**
- Global keyboard event monitoring
- Hotkey registration (⌘⇧V)
- Menu bar integration
- Quick Look preview coordination

## 🔧 Configuration

### Storage Location

Images are stored at:
```
~/Library/Application Support/iCopy/Images/
```

History data in UserDefaults:
```
UserDefaults.standard (key: "clipboardHistory")
```

### Customization

Edit these in `ClipboardManager.swift`:
```swift
private let maxHistoryItems = 50        // Max history size
private let storageKey = "clipboardHistory"  // UserDefaults key
```

Edit hotkey in `AppDelegate.swift`:
```swift
// Currently: Command + Shift + V
// Modify in setupGlobalHotkey()
```

## 🎨 Screenshots

*Coming soon*

## 🐛 Known Issues

- App Sandbox must be disabled for screenshot file detection
- Quick Look preview requires images to be saved to disk
- Global hotkey requires Accessibility permissions

See [Issues](https://github.com/YOUR_USERNAME/iCopy/issues) for full list.

## 🚀 Planned Features

See our [roadmap](https://github.com/YOUR_USERNAME/iCopy/issues?q=is%3Aissue+is%3Aopen+label%3Aenhancement) for upcoming features:

- 🏷️ Smart Categories (URLs, emails, colors, code)
- 📌 Pinned Items (never expire)
- 📚 Collections (organize by project)
- 🔄 Text Transformations (UPPER/lower, encode/decode)
- 👁️ OCR for Images (extract text from screenshots)
- ☁️ iCloud Sync (sync between Macs)
- 📊 Statistics & Insights
- 🔒 Security Features (password masking)
- And many more!

## 🤝 Contributing

Contributions are welcome! Here's how:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Setup

1. Clone the repo
2. Open in Xcode
3. Disable App Sandbox (Target → Signing & Capabilities → Remove "App Sandbox")
4. Build and run

### Code Style

- Swift 5.9+ features encouraged
- SwiftUI for UI
- Modern Swift concurrency (async/await)
- Clear comments for complex logic

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Inspired by various clipboard managers on macOS
- Built with SwiftUI and AppKit
- Uses macOS Quick Look for image previews

## 📮 Contact

- Create an [Issue](https://github.com/YOUR_USERNAME/iCopy/issues)
- Pull Requests welcome!

## ⭐ Star History

If you find iCopy useful, please give it a star! ⭐

---

Made with ❤️ by Pratham Patel and contributors
