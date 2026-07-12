# 🔍 Debug Guide - No Console Output

## The Problem

You took a screenshot and see it in Xcode's debugger:
```
Image: [file:///Users/pratham/Desktop/Screenshot%202026-02-08%20at%203.02.03%E2%80%AFPM.png]
```

But you're NOT seeing our debug logs like `📋 Clipboard changed!`

## Why This Happens

There are a few possible reasons:

### 1. App Running in Xcode vs Standalone
When you run the app from Xcode, logs go to **Xcode's console** (bottom panel)
When you run the app standalone, logs go to **Console.app**

### 2. Timer Not Firing
The clipboard monitoring timer might not be running

### 3. Change Count Not Updating
The app might think the clipboard hasn't changed

## 🧪 Let's Debug Step by Step

### Step 1: Check for Initialization Logs

In Xcode's console (bottom panel), you should see when the app starts:
```
🚀 ClipboardManager initializing...
📁 Images directory: /Users/pratham/Library/Application Support/iCopy/Images
✅ Images directory ready
📚 Loaded X items from history
👀 Clipboard monitoring started
👀 Starting clipboard monitoring. Initial change count: XXX
⏱️ Timer scheduled (checking every 0.5s)
```

**Do you see these?**
- ✅ YES → Good, monitoring is set up
- ❌ NO → ClipboardManager might not be initializing

### Step 2: Force a Clipboard Change

Try copying some **text** (not a screenshot):
```
1. Select some text anywhere
2. Press ⌘C
3. Check Xcode console immediately
```

**Should see:**
```
📋 Clipboard changed! Change count: XXX
📋 Available types: [...]
📝 Found text: [your text]
```

**Do you see this?**
- ✅ YES → Monitoring works! Issue is with image detection
- ❌ NO → Timer not firing or app not detecting changes

### Step 3: Check Timer Status

Add this test to your AppDelegate or a button:
```swift
// Test if clipboard manager is monitoring
print("Timer valid? \(clipboardManager.timer?.isValid ?? false)")
print("Current change count: \(NSPasteboard.general.changeCount)")
```

### Step 4: Manual Screenshot Test

Let's manually test the file URL detection:

```swift
// Add this as a test button in your UI or call it from AppDelegate
func testScreenshotDetection() {
    let pasteboard = NSPasteboard.general
    
    print("=== MANUAL TEST START ===")
    print("Change count: \(pasteboard.changeCount)")
    print("Types: \(pasteboard.types?.map { $0.rawValue } ?? [])")
    
    // Try reading file URLs
    if let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] {
        print("✅ Found \(urls.count) URLs:")
        for url in urls {
            print("  - \(url.absoluteString)")
            print("  - Is file? \(url.isFileURL)")
            print("  - Extension: \(url.pathExtension)")
        }
    } else {
        print("❌ No URLs found")
    }
    
    // Try reading as string
    if let string = pasteboard.string(forType: .string) {
        print("📝 String: \(string)")
    }
    
    print("=== MANUAL TEST END ===")
}
```

## 🎯 Quick Fixes to Try

### Fix 1: Rebuild and Run
```
1. In Xcode: Product → Clean Build Folder (⇧⌘K)
2. Product → Build (⌘B)
3. Product → Run (⌘R)
4. Take a screenshot
5. Check console
```

### Fix 2: Add Manual Trigger

Let's add a menu item to manually check clipboard:

Add this to your AppDelegate:
```swift
// In setupStatusBarMenu() or similar
let testItem = NSMenuItem(title: "Test Clipboard Detection", action: #selector(testClipboard), keyEquivalent: "")
testItem.target = self
menu.addItem(testItem)

@objc func testClipboard() {
    print("🧪 Manual test triggered")
    clipboardManager.checkClipboard() // Make checkClipboard() public
}
```

### Fix 3: Check Console Filtering

In Xcode's console:
1. Look for the filter box (right side)
2. Make sure it's empty or shows "All"
3. Make sure you're seeing "All Output" not just "Errors"

### Fix 4: Force a Print Test

Add this to the START of `checkClipboard()`:
```swift
print("🔔 CHECK CLIPBOARD CALLED - This should appear every 0.5s when monitoring")
```

If you DON'T see this every 0.5 seconds, the timer isn't firing!

## 🎬 Complete Test Sequence

### Test A: Text Detection
```
1. Run app from Xcode
2. Copy some text: "Hello World"
3. Wait 1 second
4. Check console for: "📝 Found text: Hello World"
```

### Test B: Screenshot File
```
1. Take screenshot: ⌘⇧4
2. Wait 1 second
3. Check console for: "🔗 Found X file URL(s)"
```

### Test C: Manual Pasteboard Check
```
1. Take screenshot: ⌘⇧4
2. In Xcode console, type:
   po NSPasteboard.general.types
3. Should show types including file URLs
```

## 🔧 Diagnostic Code

Add this helper method to ClipboardManager:

```swift
// Make this public for testing
func diagnose() {
    print("\n=== CLIPBOARD MANAGER DIAGNOSTICS ===")
    print("Timer exists: \(timer != nil)")
    print("Timer valid: \(timer?.isValid ?? false)")
    print("Last change count: \(lastChangeCount)")
    print("Current change count: \(NSPasteboard.general.changeCount)")
    print("History items: \(history.count)")
    print("Images directory: \(imagesDirectory.path)")
    
    let pasteboard = NSPasteboard.general
    print("\nPasteboard info:")
    print("  Types: \(pasteboard.types?.map { $0.rawValue } ?? [])")
    print("  Change count: \(pasteboard.changeCount)")
    
    // Try to read whatever is there
    if let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] {
        print("  URLs: \(urls.map { $0.absoluteString })")
    }
    
    if let string = pasteboard.string(forType: .string) {
        print("  String: \(string.prefix(100))")
    }
    
    print("=== END DIAGNOSTICS ===\n")
}
```

Call it from a menu item or hotkey, then take a screenshot and call it again.

## 📊 Expected vs Actual

### Expected Flow (Working)
```
1. App starts
   → "🚀 ClipboardManager initializing..."
   
2. Every 0.5s (silent unless clipboard changes)
   
3. Take screenshot
   → "📋 Clipboard changed! Change count: XXX"
   → "📋 Available types: [...]"
   → "🔗 Found 1 file URL(s)"
   → "📸 Detected image file!"
   → "✅ Successfully loaded image from file!"
```

### What You're Seeing (Not Working)
```
1. App starts
   → [Maybe no logs?]
   
2. Take screenshot
   → [No logs appear]
   
3. Debugger shows:
   → "Image: [file://...]"
```

## 🎯 Most Likely Issues

### Issue 1: Timer Not Running
**Symptoms:** No logs at all, ever
**Fix:** Check if ClipboardManager is being initialized in AppDelegate

### Issue 2: Console Filter
**Symptoms:** Logs exist but hidden
**Fix:** Clear Xcode console filter, show "All Output"

### Issue 3: Change Count Not Updating
**Symptoms:** Logs on startup but never when clipboard changes
**Fix:** Verify NSPasteboard.general.changeCount is actually changing

### Issue 4: Run Loop Issue
**Symptoms:** Timer created but never fires
**Fix:** Already fixed by adding `RunLoop.main.add(timer!, forMode: .common)`

## 🚀 Quick Test Right Now

**Run this in Xcode console (lldb):**
```
po NSPasteboard.general.changeCount
```

Then take a screenshot and run it again:
```
po NSPasteboard.general.changeCount
```

**The number should be different!** If it's the same, macOS isn't updating the pasteboard.

## 💡 Alternative: Force Check Button

Let's add a force-check mechanism. In your UI, add:

```swift
Button("Force Check Clipboard") {
    let pb = NSPasteboard.general
    print("Manual check:")
    print("  Change count: \(pb.changeCount)")
    print("  Types: \(pb.types ?? [])")
    
    if let urls = pb.readObjects(forClasses: [NSURL.self]) as? [URL] {
        print("  URLs found: \(urls)")
        
        for url in urls {
            if url.pathExtension == "png" {
                if let img = NSImage(contentsOf: url) {
                    print("  ✅ Loaded image! Size: \(img.size)")
                    clipboardManager.copyToClipboard(ClipboardItem(
                        content: "Test Image",
                        date: Date(),
                        type: .image,
                        imageFileName: "test"
                    ))
                }
            }
        }
    }
}
```

---

## 📞 Next Steps

1. **Check for initialization logs** when app starts
2. **Try copying text** to see if detection works at all
3. **Add manual test button** to force clipboard check
4. **Run diagnostics** with the helper method
5. **Report back** what you see in console!

The logs will tell us exactly what's happening (or not happening). 🔍
