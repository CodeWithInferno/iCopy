# Quick Start Guide

Welcome to iCopy! This guide will help you get started in under 5 minutes.

## 📦 Installation

### Building from Source

1. **Clone the repository:**
```bash
git clone https://github.com/yourusername/iCopy.git
cd iCopy
```

2. **Open in Xcode:**
```bash
open iCopy.xcodeproj
```

3. **Build and Run:**
- Press `⌘R` to build and run
- The app will appear in your menu bar (top-right)

4. **Grant Permissions:**
When prompted, grant these permissions:
- ✅ **Accessibility Access** - Required for global hotkey (⌘⇧V)
- ✅ **Desktop Access** - Optional, for screenshot file detection

## ⚙️ First-Time Setup

### Enable Screenshot Detection (Recommended)

**Option 1: One-Click Setup (Easiest)**
1. Right-click the iCopy icon in menu bar
2. Click **"Enable Screenshot Detection"**
3. Click **"Enable"** in the dialog
4. Done! ✅

**Option 2: Manual Setup**
Run this in Terminal:
```bash
defaults write com.apple.screencapture target clipboard
killall SystemUIServer
```

**Option 3: Use Control Key**
Just press **⌘⌃⇧4** instead of **⌘⇧4** when taking screenshots.

## 🎮 Basic Usage

### Opening iCopy

Three ways to open:
1. **Hotkey**: Press `⌘⇧V` (Command + Shift + V)
2. **Click**: Left-click the menu bar icon
3. **Menu**: Right-click icon → "Open Clipboard History"

### Navigating

| Key | Action |
|-----|--------|
| `↑ ↓` | Move up/down |
| `Enter` | Copy item and paste |
| `Space` | Preview image |
| `Esc` | Close window |
| `⌘V` | Paste after closing |

### Using Items

1. **Hover** or use **arrow keys** to select an item
2. **Click** to copy it to clipboard
3. **Press Enter** to copy and auto-paste
4. **Press Space** (on images) to preview

## 📸 Screenshots

### Three Methods

**Method 1: Normal Screenshot (after setup)**
```
⌘⇧4 → Select area → Release
```
Screenshot automatically appears in iCopy!

**Method 2: Direct to Clipboard**
```
⌘⌃⇧4 → Select area → Release
      ↑ Hold Control key
```
Works without any setup.

**Method 3: Screenshot Tool**
```
⌘⇧5 → Options → Save to: Clipboard
```
Then use normal ⌘⇧4.

## 🔍 Search

1. Open iCopy (`⌘⇧V`)
2. Start typing in the search box
3. Results filter automatically
4. Press `X` to clear search

## 🎯 Tips & Tricks

### Keyboard Shortcuts
- `⌘⇧V` - Open/close iCopy
- `↑ ↓` - Navigate items
- `Space` - Preview images
- `Enter` - Copy & paste
- `Esc` - Close

### Menu Bar
- **Left-click** - Open history
- **Right-click** - Show menu

### Quick Actions
- **Hover** - Auto-select item
- **Double-click** - Opens in separate window
- **Clear all** - Trash icon in header

## 🖼️ Working with Images

### Capturing Screenshots
1. Use setup method above
2. Take screenshot (⌘⇧4 or ⌘⌃⇧4)
3. Image appears in iCopy with thumbnail

### Viewing Images
1. Select image (hover or arrow keys)
2. Press **Space** bar
3. Image opens in Preview app
4. Close Preview when done

### Copying Images
1. Click image to copy to clipboard
2. Open any app (Notes, Pages, etc.)
3. Press ⌘V to paste

## 🗑️ Managing History

### Clear All
1. Right-click menu bar icon
2. Select "Clear History"
3. Confirm deletion

Or click the trash icon in the header.

### Storage Location
- **Text items**: UserDefaults
- **Images**: `~/Library/Application Support/iCopy/Images/`
- **Max items**: 50 (oldest auto-deleted)

## ⚠️ Troubleshooting

### "Hotkey not working"
- Go to **System Settings** → **Privacy & Security** → **Accessibility**
- Enable iCopy
- Restart the app

### "Screenshots not appearing"
- Check if screenshot detection is enabled
- Try using ⌘⌃⇧4 (with Control)
- Check Console.app for errors
- Run: `defaults read com.apple.screencapture target`
  - Should show: `clipboard`

### "Images not loading"
- Check if images directory exists:
  ```bash
  ls ~/Library/Application\ Support/iCopy/Images/
  ```
- Check app has file access permissions

### "App crashes"
- Check Console.app for crash logs
- Report issue on GitHub with logs
- Try clean build (⇧⌘K then ⌘B)

## 🎓 Learning More

### Documentation
- [README.md](README.md) - Full documentation
- [CONTRIBUTING.md](CONTRIBUTING.md) - Contributing guide
- [ISSUES.md](ISSUES.md) - Feature roadmap

### Support
- 🐛 [Report bugs](https://github.com/yourusername/iCopy/issues/new?labels=bug)
- 💡 [Request features](https://github.com/yourusername/iCopy/issues/new?labels=enhancement)
- 💬 [Ask questions](https://github.com/yourusername/iCopy/discussions)

## 🎉 You're Ready!

Start copying things and press `⌘⇧V` to see your history!

### Quick Test
1. Copy this text: `Hello iCopy! 👋`
2. Press `⌘⇧V`
3. See your clipboard history!
4. Take a screenshot (⌘⌃⇧4)
5. Press `⌘⇧V` again
6. See your screenshot!
7. Press `Space` to preview

---

**Need help?** Open an [issue](https://github.com/yourusername/iCopy/issues) or start a [discussion](https://github.com/yourusername/iCopy/discussions)!

**Enjoying iCopy?** Star us on [GitHub](https://github.com/yourusername/iCopy)! ⭐
