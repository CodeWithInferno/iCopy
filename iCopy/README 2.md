# iCopy

<div align="center">

![iCopy Logo](https://img.shields.io/badge/iCopy-Clipboard_Manager-blue)
![Platform](https://img.shields.io/badge/platform-macOS-lightgrey)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)
![License](https://img.shields.io/badge/license-MIT-green)

**A powerful, native macOS clipboard manager with image support, smart features, and beautiful UI.**

[Features](#features) • [Installation](#installation) • [Usage](#usage) • [Contributing](#contributing) • [Roadmap](#roadmap)

</div>

---

## ✨ Features

### Current Features

- 📋 **Clipboard History** - Save up to 50 clipboard items with persistent storage
- 🖼️ **Image Support** - Capture and store screenshots with thumbnails
- 🔍 **Smart Search** - Quickly find any clipboard item
- ⌨️ **Keyboard Shortcuts** - Navigate with arrows, preview with Space, paste with Enter
- 🎨 **Beautiful UI** - Native macOS design with smooth animations
- 💾 **Persistent Storage** - All items saved permanently (images included)
- 👁️ **Quick Look Preview** - Press Space to preview images in native macOS Preview
- 🎯 **Global Hotkey** - Access from anywhere with ⌘⇧V
- 📸 **One-Click Screenshot Setup** - Menu option to configure screenshot detection
- 🌙 **Menu Bar Integration** - Unobtrusive menu bar app

### How It Works

1. **Copy anything** - Text, images, screenshots
2. **Open iCopy** - Press ⌘⇧V or click the menu bar icon
3. **Navigate** - Use arrow keys or hover to select
4. **Preview** - Press Space to see images full-size
5. **Paste** - Press Enter or click to copy and paste

---

## 🚀 Installation

### Requirements

- macOS 13.0 (Ventura) or later
- Xcode 15.0 or later (for building from source)

### Building from Source

1. Clone the repository:
```bash
git clone https://github.com/yourusername/iCopy.git
cd iCopy
```

2. Open in Xcode:
```bash
open iCopy.xcodeproj
```

3. Build and run (⌘R)

4. Grant permissions:
   - **Accessibility** - For global hotkey (System Settings → Privacy & Security → Accessibility)
   - **Desktop Access** - For screenshot detection (if prompted)

### First Time Setup

**Enable Screenshot Detection:**

1. Right-click the iCopy menu bar icon
2. Click **"Enable Screenshot Detection"**
3. Click **"Enable"**
4. Now normal screenshots (⌘⇧4) will be automatically captured!

*Alternative: Use ⌘⌃⇧4 (with Control) to capture screenshots directly to clipboard*

---

## 📖 Usage

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| **⌘⇧V** | Open/close iCopy |
| **↑ ↓** | Navigate items |
| **Space** | Preview image (opens in Preview app) |
| **Enter** | Copy item and paste |
| **Esc** | Close window |
| **⌘V** | Paste after closing |

### Menu Bar Options

**Right-click the menu bar icon:**
- 📋 Open Clipboard History
- 📸 Enable Screenshot Detection
- 🗑️ Clear History
- 🚪 Quit iCopy

### Screenshot Capture

**Three ways to capture screenshots:**

1. **Normal (after setup)**: ⌘⇧4
2. **Direct to clipboard**: ⌘⌃⇧4 (with Control key)
3. **Screenshot tool**: ⌘⇧5 → Options → Save to Clipboard

---

## 🏗️ Architecture

### Tech Stack

- **SwiftUI** - Modern, declarative UI
- **Combine** - Reactive programming
- **AppKit** - Menu bar integration, global hotkeys
- **UserDefaults** - Persistent storage
- **File System** - Image storage in Application Support

### Project Structure

```
iCopy/
├── ClipboardManager.swift       # Core clipboard monitoring
├── ClipboardItem.swift          # Data model
├── ClipboardHistoryView.swift   # Main UI
├── ClipboardHistoryViewModel.swift # UI logic
├── AppDelegate.swift            # App lifecycle, hotkeys
└── ContentView.swift            # Root view
```

### Data Flow

```
Clipboard Change
    ↓
ClipboardManager (monitors every 0.5s)
    ↓
Detect: Text, Image, or File URL
    ↓
Save to UserDefaults + File System (for images)
    ↓
Update @Published history array
    ↓
UI updates automatically (SwiftUI)
```

---

## 🎯 Roadmap

We have ambitious plans for iCopy! Check out our [GitHub Issues](https://github.com/yourusername/iCopy/issues) for detailed feature requests.

### Phase 1: Core Features ✅

- [x] Basic clipboard history
- [x] Image support with thumbnails
- [x] Search functionality
- [x] Keyboard navigation
- [x] Quick Look preview
- [x] Menu bar integration
- [x] One-click screenshot setup

### Phase 2: Smart Features 🚧

- [ ] Smart categories (URLs, emails, colors, code)
- [ ] Pinned items (⌘1-9 shortcuts)
- [ ] Favorites/starred items
- [ ] Text transformations (UPPER/lower, encode, trim)
- [ ] Duplicate detection

### Phase 3: Advanced Features 🔮

- [ ] Snippets & templates
- [ ] Collections (organize by project)
- [ ] OCR for images (extract text)
- [ ] iCloud sync
- [ ] Rich previews (URL, code, JSON)

### Phase 4: Power User Features 🎓

- [ ] Multi-selection
- [ ] Batch operations
- [ ] Export/import
- [ ] Statistics & insights
- [ ] Automation & workflows

[See all feature requests →](https://github.com/yourusername/iCopy/issues?q=is%3Aissue+is%3Aopen+label%3Aenhancement)

---

## 🤝 Contributing

We welcome contributions! Here's how you can help:

### Ways to Contribute

- 🐛 **Report bugs** - Open an issue with details
- 💡 **Suggest features** - Share your ideas
- 📝 **Improve docs** - Fix typos, add examples
- 🔧 **Submit PRs** - Fix bugs or implement features
- ⭐ **Star the repo** - Show your support!

### Development Setup

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes
4. Test thoroughly
5. Commit: `git commit -m 'Add amazing feature'`
6. Push: `git push origin feature/amazing-feature`
7. Open a Pull Request

### Code Style

- Use **Swift 6.0** features
- Follow **Swift API Design Guidelines**
- Write **descriptive comments**
- Add **print statements** for debugging
- Keep **functions focused** and small

### Testing

Before submitting a PR:
- [ ] App builds without errors
- [ ] All features work as expected
- [ ] No crashes or memory leaks
- [ ] Tested on macOS 13+ (Ventura)

---

## 🐛 Known Issues

- **Sandbox Mode**: App Sandbox must be disabled for screenshot file detection. We currently use direct clipboard detection as a workaround.
- **Screenshot Detection**: Requires one-time setup to capture normal screenshots (⌘⇧4). Alternative: Use ⌘⌃⇧4 (with Control).

[See all issues →](https://github.com/yourusername/iCopy/issues)

---

## 📝 License

This project is licensed under the **MIT License** - see the [LICENSE](LICENSE) file for details.

```
MIT License

Copyright (c) 2026 iCopy Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

---

## 🙏 Acknowledgments

- Built with ❤️ using **Swift** and **SwiftUI**
- Inspired by the need for a better clipboard manager on macOS
- Thanks to all contributors and users!

---

## 📬 Contact & Support

- 🐛 **Issues**: [GitHub Issues](https://github.com/yourusername/iCopy/issues)
- 💬 **Discussions**: [GitHub Discussions](https://github.com/yourusername/iCopy/discussions)
- ⭐ **Star** us on GitHub if you find iCopy useful!

---

<div align="center">

**Made with ❤️ for the macOS community**

[Report Bug](https://github.com/yourusername/iCopy/issues/new?labels=bug) • [Request Feature](https://github.com/yourusername/iCopy/issues/new?labels=enhancement) • [⭐ Star](https://github.com/yourusername/iCopy)

</div>
