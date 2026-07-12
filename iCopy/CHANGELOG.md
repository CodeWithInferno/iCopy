# Changelog

All notable changes to iCopy will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Planned Features
- Smart categories and auto-detection
- Pinned items with ⌘1-9 shortcuts
- Text transformations
- Favorites/starred items
- OCR for images
- iCloud sync
- Collections and organization

See [ISSUES.md](ISSUES.md) for the complete roadmap.

## [1.0.0] - 2026-02-08

### Added
- Initial release of iCopy
- Clipboard history (up to 50 items)
- Image support with persistent storage
- Screenshot detection and capture
- Search functionality
- Keyboard navigation (arrows, Enter, Space, Esc)
- Quick Look preview for images (Space bar)
- Global hotkey (⌘⇧V)
- Menu bar integration
- One-click screenshot setup
- Right-click context menu
- Clear history option
- Beautiful native macOS UI

### Features
- **Clipboard Monitoring**: Automatically saves text and images every 0.5s
- **Persistent Storage**: All items saved to disk, survives app restart
- **Image Storage**: Screenshots saved as PNG files with thumbnails
- **Quick Access**: Global hotkey and menu bar icon
- **Smart Detection**: Detects text, images, and file URLs
- **Native Preview**: Space bar opens images in macOS Preview app
- **Easy Setup**: One-click menu option to enable screenshot detection

### Technical
- Built with Swift 6.0 and SwiftUI
- Uses Combine for reactive programming
- AppKit integration for global hotkeys
- UserDefaults for data persistence
- File system storage for images
- NSWorkspace integration for previews

### Known Issues
- App Sandbox must be disabled for full file system access
- Screenshot detection requires one-time setup or use of ⌘⌃⇧4

## Release Notes

### v1.0.0 - The Beginning 🎉

This is the first public release of iCopy! After extensive development and testing, we're excited to share this powerful clipboard manager with the macOS community.

**What makes iCopy special?**
- 🖼️ Full image support (most clipboard managers ignore images)
- 📸 Screenshot detection (automatically captures your screenshots)
- 👁️ Native Quick Look (uses macOS Preview app)
- ⚡ Lightning fast (efficient clipboard monitoring)
- 🎨 Beautiful UI (native macOS design)
- 🆓 Free and open source (MIT license)

**Getting started:**
1. Build and run from Xcode
2. Grant Accessibility permission
3. Right-click menu bar icon → "Enable Screenshot Detection"
4. Start copying!

**Next steps:**
We have an ambitious roadmap with 27+ planned features. Check out [ISSUES.md](ISSUES.md) to see what's coming and contribute!

---

[Unreleased]: https://github.com/yourusername/iCopy/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yourusername/iCopy/releases/tag/v1.0.0
