# 🔓 Disable App Sandbox to Access Real Desktop

## The Problem

Your console showed:
```
📍 Monitoring screenshots in: /Users/pratham/Library/Containers/com.pratham.iCopy/Data/Desktop
```

This is the **sandboxed container Desktop**, not your real Desktop at `/Users/pratham/Desktop`!

## ✅ The Solution

### Step 1: Disable App Sandbox

1. In Xcode, select your project in the left sidebar
2. Select your app target
3. Go to **"Signing & Capabilities"** tab
4. Find **"App Sandbox"** capability
5. Click the **"−" button** to remove it

**OR** if you want to keep sandbox:

6. Keep App Sandbox enabled
7. Under "File Access", check **"User Selected File"** → **Read/Write**
8. Add these entitlements:
   - ✅ **Downloads Folder** → Read/Write
   - ✅ **Pictures Folder** → Read Only
   - ✅ **User Selected File** → Read/Write

### Step 2: Clean Build

```
⇧⌘K  (Clean Build Folder)
⌘B   (Build)
⌘R   (Run)
```

### Step 3: Grant Permissions

When you run the app, macOS will ask for permissions:
- ✅ Allow access to Desktop
- ✅ Allow access to Downloads (if needed)
- ✅ Allow file system access

## 🧪 Verify It Works

After disabling sandbox, the console should show:
```
📸 Setting up screenshot monitoring...
📁 Also monitoring: /Users/pratham/Desktop  ← Real Desktop!
✅ Listening for screenshot system notifications
✅ File system monitoring active
```

Not this:
```
❌ /Users/pratham/Library/Containers/.../Data/Desktop  ← Sandboxed!
```

## 🎯 New Detection Methods

I've added **3 different ways** to detect screenshots:

### Method 1: System Notifications
```swift
DistributedNotificationCenter
  → Listens for: "com.apple.screencapture.png"
  → Listens for: "com.apple.screencapture.complete"
  → Fastest detection!
```

### Method 2: File System Monitoring
```swift
NSMetadataQuery
  → Watches: ~/Desktop
  → Filters: Files with "Screenshot" in name
  → Recent: Created within last 10 seconds
```

### Method 3: Fallback Check
```swift
Manual scan of Desktop folder
  → Finds: Latest PNG with "Screenshot"
  → Age: Less than 5 seconds old
  → Used if other methods miss it
```

## 📝 Full Steps

### Option A: Completely Disable Sandbox (Easiest)

1. **Xcode** → Select project → Target → Signing & Capabilities
2. Click **"− App Sandbox"** to remove it completely
3. Clean and rebuild
4. Done! App now has full file system access

### Option B: Keep Sandbox with Permissions

1. Keep App Sandbox enabled
2. Enable these under "File Access":
   ```
   ✅ Downloads Folder → Read/Write
   ✅ Pictures Folder → Read Only
   ✅ User Selected File → Read/Write
   ✅ (Optional) Photos Library → Read Only
   ```
3. Add a bookmark to Desktop folder:
   ```swift
   // Ask user to grant Desktop access once
   let openPanel = NSOpenPanel()
   openPanel.directoryURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
   openPanel.canChooseDirectories = true
   openPanel.canChooseFiles = false
   openPanel.message = "Grant access to Desktop to detect screenshots"
   ```

## 🔍 Debug: Check Current Path

Add this to see what path is being monitored:

```swift
let realDesktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
print("Real Desktop: \(realDesktop.path)")

let sandboxDesktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
print("Sandbox Desktop: \(sandboxDesktop?.path ?? "none")")
```

**Expected output (without sandbox):**
```
Real Desktop: /Users/pratham/Desktop
Sandbox Desktop: /Users/pratham/Desktop
```

**Current output (with sandbox):**
```
Real Desktop: /Users/pratham/Desktop
Sandbox Desktop: /Users/pratham/Library/Containers/.../Data/Desktop
```

## 🎬 After Disabling Sandbox

1. Clean build (⇧⌘K)
2. Build (⌘B)
3. Run (⌘R)
4. Take screenshot (⌘⇧4)
5. Check console for:
   ```
   📸 Screenshot notification received: com.apple.screencapture.png
   📸 Found latest screenshot: Screenshot 2026-02-08 at...
   ✅ Loaded screenshot: Screenshot... - Size: (1920.0, 1080.0)
   Image saved to: /Users/.../iCopy/Images/...
   ```
6. Open iCopy → See your screenshot! 🎉

## ⚠️ Important Notes

### Without App Sandbox
- ✅ App can access all files
- ✅ No permission dialogs needed
- ❌ Cannot distribute on Mac App Store
- ✅ Can distribute directly or via web

### With App Sandbox
- ✅ More secure
- ✅ Can distribute on Mac App Store
- ❌ Need to request file permissions
- ❌ More complex to set up

## 🚀 Recommended Approach

**For development/personal use:**
→ Disable App Sandbox (easiest)

**For Mac App Store:**
→ Keep sandbox, request Desktop access via NSOpenPanel

## 💡 Alternative: Use Security-Scoped Bookmark

If you keep sandbox enabled, save a bookmark to Desktop:

```swift
func requestDesktopAccess() {
    let openPanel = NSOpenPanel()
    let desktop = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
    openPanel.directoryURL = desktop
    openPanel.canChooseDirectories = true
    openPanel.canChooseFiles = false
    openPanel.message = "Please select your Desktop folder to monitor screenshots"
    
    openPanel.begin { response in
        if response == .OK, let url = openPanel.url {
            // Save security-scoped bookmark
            do {
                let bookmarkData = try url.bookmarkData(
                    options: .withSecurityScope,
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                UserDefaults.standard.set(bookmarkData, forKey: "desktopBookmark")
                print("✅ Desktop access granted and saved")
            } catch {
                print("❌ Failed to create bookmark: \(error)")
            }
        }
    }
}
```

Then use it:

```swift
func getDesktopURL() -> URL? {
    guard let bookmarkData = UserDefaults.standard.data(forKey: "desktopBookmark") else {
        return nil
    }
    
    do {
        var isStale = false
        let url = try URL(
            resolvingBookmarkData: bookmarkData,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        )
        
        _ = url.startAccessingSecurityScopedResource()
        return url
    } catch {
        print("❌ Failed to resolve bookmark: \(error)")
        return nil
    }
}
```

---

## ✅ Quick Fix (Right Now)

1. **Disable App Sandbox** in Xcode
2. **Clean build** (⇧⌘K)
3. **Run** (⌘R)
4. **Take screenshot** (⌘⇧4)
5. **Check console** - should see real Desktop path
6. **Open iCopy** - screenshot should be there!

That's it! No more sandboxed container Desktop. 🎉
