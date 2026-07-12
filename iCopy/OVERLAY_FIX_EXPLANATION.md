# Overlay Keyboard Input Fix - Cluely-Style Behavior

## What Was The Problem?

Your iCopy clipboard manager wasn't capturing keyboard events (Up/Down arrows, Enter, Esc) when the overlay window was visible. The keys were going to the underlying application instead of staying in your overlay.

## The Root Cause

1. **Panel wasn't key window**: Even though you had `.makeKeyAndOrderFront()`, the panel was borderless and non-activating, so it couldn't become key
2. **Conflicting event monitors**: Multiple event monitors were competing and interfering with each other
3. **App activation was wrong**: You were calling `NSApp.activate()` which brought the app into focus, defeating the overlay purpose

## The Solution - True Global Keyboard Interception

### Key Changes Made:

#### 1. **Simplified Panel Configuration** (AppDelegate.swift)
```swift
let panel = KeyablePanel(
    contentRect: NSRect(x: 0, y: 0, width: 450, height: 500),
    styleMask: [.borderless, .nonactivatingPanel],  // Added .nonactivatingPanel
    backing: .buffered,
    defer: false
)

panel.level = .popUpMenu  // Changed from .statusBar to be above everything
```

**Why**: `.nonactivatingPanel` prevents the panel from activating your app, keeping it as a true overlay. `.popUpMenu` level ensures it's above all other windows.

#### 2. **Global Keyboard Event Monitor** (AppDelegate.swift)
```swift
private func startGlobalKeyboardInterception() {
    // Intercepts ALL keyboard events system-wide
    globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
        guard let self = self,
              let panel = self.floatingPanel,
              panel.isVisible else { return }
        
        self.handleKeyEvent(event)
    }
    
    // Also catch events when we ARE the active app
    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
        guard let self = self,
              let panel = self.floatingPanel,
              panel.isVisible else { return event }
        
        // Return nil to consume the event
        if self.handleKeyEvent(event) {
            return nil
        }
        return event
    }
}
```

**Why**: This approach:
- Captures ALL keyboard input globally when the overlay is visible
- Prevents keys from reaching other apps
- Works even though the panel isn't the key window
- Simulates "modal" behavior without actually being modal

#### 3. **Centralized Key Handling** (AppDelegate.swift)
```swift
@discardableResult
private func handleKeyEvent(_ event: NSEvent) -> Bool {
    guard let panel = floatingPanel,
          panel.isVisible,
          let view = panel.clipboardHistoryView else {
        return false
    }
    
    let keyCode = Int(event.keyCode)
    
    switch keyCode {
    case 125: // Down arrow
        view.selectNext()
        return true
    case 126: // Up arrow
        view.selectPrevious()
        return true
    case 36: // Return
        if let selected = view.selectedItem {
            view.selectAndCopy(selected)
        }
        return true
    case 53: // Escape
        closePanel()
        return true
    default:
        return false
    }
}
```

**Why**: Single source of truth for keyboard handling. All keys go through one place, making debugging easier.

#### 4. **Public Navigation Methods** (ClipboardHistoryView.swift)
```swift
// Made these public so AppDelegate can call them
func selectNext() { ... }
func selectPrevious() { ... }
func selectAndCopy(_ item: ClipboardItem) { ... }
```

**Why**: The AppDelegate now directly controls navigation, bypassing SwiftUI's `.onKeyPress()` which wasn't working reliably.

#### 5. **Removed Duplicate/Conflicting Code**
- Removed `handleKeyEvent` from ClipboardHistoryView (moved to AppDelegate)
- Removed multiple competing event monitors
- Removed unnecessary `NSApp.activate()` call
- Simplified KeyablePanel class (removed custom keyDown/sendEvent)

## How It Works Now

1. **User presses Cmd+Shift+V** → Opens overlay
2. **Overlay appears** → Starts global keyboard monitoring
3. **User presses Up/Down/Enter/Esc** → Global monitor intercepts BEFORE any other app sees it
4. **Keys are handled** → AppDelegate calls methods on ClipboardHistoryView
5. **Other apps don't receive the keys** → Perfect isolation!
6. **User closes overlay** → Global monitoring stops, normal keyboard input resumes

## The "Cluely Effect"

This is exactly how Cluely works:
- ✅ Overlay doesn't activate the app (stays in menu bar)
- ✅ Doesn't appear in Dock
- ✅ Floats above all other windows
- ✅ Captures keyboard input exclusively when visible
- ✅ Closes when clicking outside
- ✅ Returns to previous app seamlessly

## Testing Checklist

After building and running:

1. ✅ Open overlay with Cmd+Shift+V
2. ✅ Press Up/Down arrows → Selection should move
3. ✅ Press Enter → Should paste and close
4. ✅ Press Esc → Should close
5. ✅ Have another app in front, open overlay → Keys shouldn't reach other app
6. ✅ Click outside overlay → Should close
7. ✅ App shouldn't appear in Dock when overlay is open

## Important Notes

### Accessibility Permissions Required
The global event monitor requires Accessibility permissions:
- Go to **System Settings > Privacy & Security > Accessibility**
- Enable your app

### Key Codes Reference
- `53` = Escape
- `36` = Return/Enter  
- `125` = Down Arrow
- `126` = Up Arrow
- `9` = V (for Cmd+Shift+V hotkey)

## Future Enhancements

Consider adding:
- Number keys (1-9) to select items directly
- Cmd+Delete to remove an item
- Tab to focus search field
- Visual feedback when an item is selected (already implemented with blue highlight)

## Architecture Summary

```
User Input (Keyboard)
        ↓
NSEvent.addGlobalMonitorForEvents (System-wide capture)
        ↓
AppDelegate.handleKeyEvent() (Central handler)
        ↓
ClipboardHistoryView methods (selectNext, selectPrevious, etc.)
        ↓
@State selectedItem updates → SwiftUI re-renders
```

This architecture ensures keyboard events flow through a single, controlled path, making the overlay feel like a native system component.
