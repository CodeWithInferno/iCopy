# 📸 Screenshot Detection Debug Guide

## 🎯 What's New

### Enhanced Image Display
- **Larger thumbnails**: 60x60 (was 50x50)
- **Better visibility**: Shadow, border, and preview icon
- **Preview feature**: Double-click any image to see full-size preview
- **Zoom controls**: Zoom in/out, pinch to zoom, reset

### Debug Logging
The app now prints to Console when detecting clipboard items:
```
📋 Clipboard types available: [...]
✅ Found image via data
✅ Found text: Hello World
```

## 🔍 How to Debug Screenshot Detection

### Step 1: Check Console Logs
1. Open **Console.app** (Applications → Utilities → Console)
2. In the search bar, type: `iCopy` or your app name
3. Take a screenshot (⌘⇧4)
4. Look for output like:
   ```
   📋 Clipboard types available: [public.png, public.tiff, ...]
   ✅ Found image via data
   Image saved to: /Users/.../iCopy/Images/image_1738994123.456789.png
   ```

### Step 2: Verify Screenshot Type
When you take a screenshot with macOS, check what appears in Console:

**Expected pasteboard types:**
- `public.png` - Screenshot as PNG
- `public.tiff` - Screenshot as TIFF
- `public.file-url` - File path (if saved to desktop)

### Step 3: Test Different Screenshot Methods

#### Test 1: Selection Screenshot
```bash
# Take a screenshot of selection
⌘⇧4 → Select area → Release
```
Check Console for: `✅ Found image via data`

#### Test 2: Full Screen Screenshot
```bash
# Take a screenshot of entire screen
⌘⇧3
```
Check Console for: `✅ Found image via data`

#### Test 3: Window Screenshot
```bash
# Take a screenshot of a window
⌘⇧4 → Press Space → Click window
```
Check Console for: `✅ Found image via data`

## 🐛 Common Issues & Solutions

### Issue 1: "Screenshot saved to Desktop, not clipboard"
**Problem**: macOS saves screenshots to Desktop by default (macOS Mojave+)

**Solution**: Change screenshot settings
```bash
# Open Screenshot app
⌘⇧5

# Click "Options"
# Under "Save to:" select "Clipboard"
```

**Alternative**: Hold Control while taking screenshot
```bash
⌘⌃⇧4  # Screenshot to clipboard (not file)
```

### Issue 2: "No image appears in iCopy"
**Checklist**:
- [ ] Is clipboard monitoring running? Check Console for periodic checks
- [ ] Did you wait 0.5 seconds? (Detection interval)
- [ ] Is the image saved to clipboard or file?
- [ ] Check Console for `📋 Clipboard types available`

### Issue 3: "Image shows as broken icon"
**Possible causes**:
1. Image file was deleted
2. File permissions issue
3. Image failed to save

**Check**:
```bash
# Open images directory
open ~/Library/Application\ Support/iCopy/Images/

# List all images
ls -la ~/Library/Application\ Support/iCopy/Images/
```

### Issue 4: "Can't see preview when double-clicking"
**Make sure**:
- You're double-clicking, not single-clicking
- The image loaded successfully (check for preview icon in corner)
- Look for errors in Console

## 🧪 Manual Testing Steps

### Complete Test Flow
1. **Open Console.app** and filter for your app
2. **Take screenshot to clipboard**: ⌘⌃⇧4 (hold Control!)
3. **Check Console** - Should see:
   ```
   📋 Clipboard types available: [NSPasteboardTypePNG, ...]
   ✅ Found image via data
   Image saved to: /Users/.../Images/image_XXX.png
   ```
4. **Open iCopy** (your hotkey)
5. **Verify**:
   - Image appears with 60x60 thumbnail
   - Shows "Image (width × height)"
   - Has small eye icon in corner
   - Shows "Double-click to preview" hint

6. **Double-click the image**
   - Full-size preview opens
   - Can zoom in/out
   - Shows image dimensions

7. **Single-click the image**
   - Copies to clipboard
   - Can paste in other apps

### Test Image Persistence
1. Add several images to history
2. **Quit iCopy completely** (⌘Q)
3. **Relaunch iCopy**
4. Open history - images should still be there!

## 🔧 Force Screenshot to Clipboard

### Option 1: System Settings
```
System Settings → Keyboard → Keyboard Shortcuts → Screenshots
Check: "Save picture of selected area to the clipboard"
```

### Option 2: Terminal Command
```bash
# Check current screenshot location
defaults read com.apple.screencapture location

# Set to save to clipboard by default
defaults write com.apple.screencapture target clipboard
killall SystemUIServer
```

### Option 3: Use Screenshot.app
```bash
# Open screenshot tool
⌘⇧5

# Click "Options" → "Save to" → "Clipboard"
```

## 📊 Expected Console Output

### Successful Image Capture
```
📋 Clipboard types available: [
    "public.png",
    "public.tiff",
    "dyn.ah62d4rv4gu8yc6durvwwa3xmrvw1gkdusm1044pxqyuha2pxsvw0e55bsmwca7d3sbwu"
]
✅ Found image via data
Image saved to: /Users/yourname/Library/Application Support/iCopy/Images/image_1738994567.123456.png
```

### Text Capture (for comparison)
```
📋 Clipboard types available: [
    "public.utf8-plain-text"
]
✅ Found text: Hello World
```

## 🎨 New UI Features

### Image Preview Window
- **Dark overlay** with 85% opacity
- **Zoomable image** (50% to 300%)
- **Pinch to zoom** on trackpad
- **Zoom controls** with buttons
- **Image info** showing dimensions
- **Close with Esc** or click background

### Enhanced Thumbnails
- **60×60 size** (more visible)
- **Rounded corners** (8pt radius)
- **Drop shadow** for depth
- **Border** (white when selected)
- **Preview icon** (eye symbol in corner)
- **Hint text**: "Double-click to preview"

## 📝 Troubleshooting Checklist

```
[ ] Screenshot set to save to clipboard (not Desktop)
[ ] iCopy is running in background
[ ] Console shows clipboard detection
[ ] Waited at least 0.5 seconds after screenshot
[ ] Images directory exists and is writable
[ ] No errors in Console.app
[ ] Double-click works for preview
[ ] Single-click copies image back to clipboard
```

## 🆘 Still Not Working?

### Get Diagnostic Info
Run these commands in Terminal:

```bash
# Check if images directory exists
ls -la ~/Library/Application\ Support/iCopy/Images/

# Check permissions
ls -ld ~/Library/Application\ Support/iCopy/

# Check default screenshot behavior
defaults read com.apple.screencapture

# Test pasteboard directly (in another Terminal)
pbpaste > /tmp/test_clipboard.txt
cat /tmp/test_clipboard.txt
```

### Check App Permissions
1. System Settings → Privacy & Security
2. Check these permissions:
   - **Accessibility** (for clipboard monitoring)
   - **Screen Recording** (for screenshots, if needed)

### Reset Clipboard History
If things seem broken:
```bash
# Clear UserDefaults
defaults delete com.yourname.iCopy clipboardHistory

# Delete all images
rm -rf ~/Library/Application\ Support/iCopy/Images/*

# Restart the app
```

## 🎯 Quick Command Reference

| Action | Shortcut | Result |
|--------|----------|--------|
| Screenshot to clipboard | ⌘⌃⇧4 | Immediately available |
| Screenshot to file | ⌘⇧4 | Saved to Desktop |
| Screenshot tool | ⌘⇧5 | Options menu |
| Open Console | Spotlight → "Console" | See debug logs |
| Open iCopy images | `open ~/Library/...` | View stored files |

---

## 💡 Pro Tips

1. **Always use ⌘⌃⇧4** (with Control) to ensure clipboard capture
2. **Wait 0.5s** after screenshot before opening iCopy
3. **Check Console first** when debugging
4. **Test with simple screenshot** before complex ones
5. **Verify file saved** in images directory

---

**Need more help?** Check Console.app output and look for error messages! 🔍
