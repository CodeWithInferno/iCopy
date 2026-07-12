# iCopy - Quick Start Guide

## What Was Fixed

Your clipboard manager now works like **Cluely** - a true overlay that captures keyboard input!

### Before ❌
- Arrow keys went to the app behind the overlay
- Had to use complex modifier combinations (Cmd+Option+Arrow)
- Felt clunky and unreliable

### After ✅
- Simple Up/Down arrows work perfectly
- Enter to select, Esc to close
- Feels like a native macOS feature
- No other app receives keys while overlay is open

## How to Use

1. **Open overlay**: Press `Cmd + Shift + V` (or click menu bar icon)
2. **Navigate**: Use `↑` and `↓` arrow keys
3. **Select**: Press `Enter` to paste selected item
4. **Close**: Press `Esc` or click outside the overlay
5. **Search**: Type to filter (search box auto-focuses)

## First Time Setup

⚠️ **Important**: Grant Accessibility Permissions

1. Build and run your app
2. Press `Cmd + Shift + V` to open overlay
3. macOS will prompt for Accessibility access
4. Go to **System Settings > Privacy & Security > Accessibility**
5. Enable **iCopy**
6. Restart the app

Without this permission, the global hotkey and keyboard interception won't work.

## Architecture Overview

```
┌─────────────────────────────────────┐
│     User Presses Cmd+Shift+V        │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  AppDelegate.togglePanel()          │
│  - Creates KeyablePanel             │
│  - Shows overlay (non-activating)   │
│  - Starts global key monitoring     │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  User Presses Up/Down/Enter/Esc     │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  NSEvent.addGlobalMonitorForEvents  │
│  (Intercepts BEFORE other apps)     │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  AppDelegate.handleKeyEvent()       │
│  - Identifies key pressed           │
│  - Calls appropriate method         │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  ClipboardHistoryView methods       │
│  - selectNext()                     │
│  - selectPrevious()                 │
│  - selectAndCopy()                  │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│  SwiftUI Updates UI                 │
│  @State selectedItem changes        │
│  Blue highlight moves               │
└─────────────────────────────────────┘
```

## Key Technical Details

### 1. Panel Configuration
```swift
styleMask: [.borderless, .nonactivatingPanel]
level: .popUpMenu
```
- `.nonactivatingPanel` = Panel doesn't activate the app (stays in menu bar)
- `.popUpMenu` level = Above all other windows

### 2. Global Keyboard Interception
```swift
NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
    // Captures ALL keyboard events system-wide
}
```
- Intercepts keys BEFORE any other app sees them
- Only active when overlay is visible
- Automatically stops when overlay closes

### 3. State Management
```swift
@State var selectedItem: ClipboardItem?  // Made non-private
```
- AppDelegate can directly access and modify
- SwiftUI automatically updates UI when changed

## Troubleshooting

### Keys Not Working?
1. Check Accessibility permissions (System Settings)
2. Look at console logs for "⬇️" "⬆️" "↩️" emojis
3. Ensure overlay is actually visible (`print` statements in handleKeyEvent)

### Overlay Not Appearing?
1. Check menu bar icon is present
2. Try clicking icon directly (not just hotkey)
3. Check console for "🔵 showPanel called"

### Paste Not Working?
1. Accessibility permissions required for simulating Cmd+V
2. Make sure previous app is correctly remembered
3. Check console for "🟣 Pasting item"

## Customization Ideas

### Add More Shortcuts
In `AppDelegate.handleKeyEvent()`:
```swift
case 51: // Delete key
    clipboardManager.removeItem(view.selectedItem)
    return true
case 18...26: // Number keys 1-9
    let index = keyCode - 18
    if index < view.filteredHistory.count {
        view.selectAndCopy(view.filteredHistory[index])
    }
    return true
```

### Change Hotkey
In `AppDelegate.setupGlobalHotkey()`:
```swift
// Current: Cmd+Shift+V
// Change to Cmd+Option+C:
if event.modifierFlags.contains([.command, .option]) && event.keyCode == 8 {
```

### Adjust Window Size
In `AppDelegate.showPanel()`:
```swift
let panel = KeyablePanel(
    contentRect: NSRect(x: 0, y: 0, width: 500, height: 600),  // Wider/taller
    ...
)
```

## Files Modified

1. **AppDelegate.swift**
   - Simplified panel creation
   - Added global keyboard interception
   - Centralized key handling

2. **ClipboardHistoryView.swift**
   - Made navigation methods public
   - Made selectedItem accessible
   - Removed duplicate key handling

## Next Steps

Consider adding:
- [ ] Pin favorite items
- [ ] Rich text support
- [ ] Image preview
- [ ] Copy count tracking
- [ ] Tags/categories
- [ ] Keyboard shortcut customization in UI
- [ ] Multiple clipboard "boards"

Enjoy your Cluely-style clipboard manager! 🎉
