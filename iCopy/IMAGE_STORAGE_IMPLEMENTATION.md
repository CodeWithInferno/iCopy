# Image Storage Implementation

## Overview
iCopy now supports persistent image storage! When you take screenshots or copy images, they are:
- **Automatically detected** from the clipboard
- **Saved to disk** in a permanent location
- **Displayed with thumbnails** in the history view
- **Preserved across app restarts** - they won't disappear!

## What Changed

### 1. ClipboardItem (Enhanced)
- Added `imageFileName` property to store the filename of saved images
- Made the struct `Codable` for proper persistence
- Added `image` computed property to load images from disk
- Changed equality check to use `id` instead of content

### 2. ClipboardManager (Major Updates)
**New Features:**
- Creates persistent image storage directory at `~/Library/Application Support/iCopy/Images/`
- Detects images from clipboard (screenshots, copied images, etc.)
- Saves images as PNG files with unique timestamps
- Loads and restores images when app restarts
- Cleans up orphaned images automatically

**Image Detection:**
```swift
// Now checks for images BEFORE text
if let image = NSImage(pasteboard: pasteboard) {
    addImageToHistory(image: image)
    return
}
```

**Persistent Storage:**
- Images saved with filename pattern: `image_<timestamp>.png`
- Location: `~/Library/Application Support/iCopy/Images/`
- Automatic cleanup when history limit is reached
- Automatic cleanup when clearing history

### 3. ClipboardHistoryView (Enhanced UI)
**Image Thumbnails:**
- Shows 50x50 image preview for image items
- Rounded corners with subtle border
- Falls back to icon if image can't be loaded
- Shows dimensions in the text (e.g., "Image (1920 × 1080)")

## How It Works

### Taking a Screenshot
1. Press ⌘⇧4 or ⌘⇧3 to take a screenshot
2. The image is automatically added to your clipboard
3. iCopy detects it within 0.5 seconds
4. Image is saved to `~/Library/Application Support/iCopy/Images/`
5. A thumbnail appears in your history

### Copying an Image
1. Copy any image from any app (right-click → Copy)
2. iCopy automatically detects and saves it
3. Image persists even after restart

### Using Stored Images
1. Click on an image item in the history
2. The full image is copied back to your clipboard
3. You can paste it anywhere (⌘V)

## Storage Management

### Automatic Cleanup
- **History Limit**: Only the most recent 50 items are kept
- **Orphaned Files**: Files not referenced in history are deleted on app launch
- **Clear All**: Deleting history also removes all image files

### Manual Cleanup
If you want to manually clean up, images are stored at:
```
~/Library/Application Support/iCopy/Images/
```

You can safely delete this folder when the app is closed, though it will be recreated on next launch.

## File Structure
```
~/Library/Application Support/
└── iCopy/
    └── Images/
        ├── image_1738994123.456789.png
        ├── image_1738994125.123456.png
        └── image_1738994128.789012.png
```

## Technical Details

### Image Format
- All images are saved as **PNG** for lossless quality
- Original aspect ratio is preserved
- Thumbnails are generated on-the-fly (50×50 with aspect fill)

### Performance
- Images are loaded lazily (only when needed)
- Thumbnail generation is efficient
- No memory leaks - images are released after display

### Data Persistence
- Uses `JSONEncoder/JSONDecoder` for saving history
- Includes `id`, `content`, `date`, `type`, and `imageFileName`
- Stored in `UserDefaults` under key `"clipboardHistory"`

## Testing

### Test Image Capture
1. Take a screenshot: ⌘⇧4
2. Open iCopy history (your configured hotkey)
3. Verify the screenshot appears with thumbnail
4. Click it to copy
5. Paste somewhere to verify (⌘V)

### Test Persistence
1. Add several images to history
2. Quit iCopy completely
3. Relaunch iCopy
4. Open history - images should still be there with thumbnails!

### Test Cleanup
1. Fill history with 55+ items (including images)
2. Verify oldest images are deleted
3. Click "Clear All" button
4. Verify all image files are deleted from disk

## Future Enhancements

Possible improvements:
- [ ] Add image preview on hover/click
- [ ] Support for different image formats (JPEG, HEIC, etc.)
- [ ] Compression options for large images
- [ ] Export/import functionality
- [ ] Quick Look integration
- [ ] Image editing capabilities

## Troubleshooting

**Images not appearing?**
- Check if clipboard monitoring is running
- Verify permissions in System Settings → Privacy & Security
- Check console for error messages

**Images disappearing?**
- Verify the app support directory exists and is writable
- Check if you're hitting the 50-item history limit
- Look for cleanup logs in console

**Can't paste images?**
- Make sure the destination app supports pasted images
- Try copying the image again from history
- Check if the image file still exists on disk

---

**Note**: This implementation ensures your clipboard images are never lost due to macOS clearing temporary clipboard data!
