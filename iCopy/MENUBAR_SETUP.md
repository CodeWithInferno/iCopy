# iCopy - Menu Bar Configuration

## To make this a proper menu bar app (without Dock icon):

### Step 1: Add Info.plist Entry
1. In Xcode, select your **iCopy** target
2. Go to the **Info** tab
3. Click the **+** button to add a new key
4. Add key: `Application is agent (UIElement)` or raw key `LSUIElement`
5. Set the value to **YES** (Boolean)

### Step 2: Run the App
After adding the Info.plist entry:
- The app will **NOT** appear in the Dock
- You'll see a clipboard icon in the **menu bar** (top-right corner)
- Click the icon to show clipboard history
- Press **⌘⇧V** from any app to show the overlay

### Step 3: Enable Accessibility (for global hotkey)
For the global hotkey to work system-wide:
1. Go to **System Settings** > **Privacy & Security** > **Accessibility**
2. Add **iCopy** to the list and enable it

## Features:
✅ Menu bar app (no Dock icon)
✅ Global hotkey: ⌘⇧V 
✅ Click menu bar icon to show history
✅ Monitors clipboard automatically
✅ Works across all apps

## Alternative: Add via Code
Add this to your iCopyApp.swift init if Info.plist doesn't work:

```swift
init() {
    NSApp.setActivationPolicy(.accessory)
}
```
