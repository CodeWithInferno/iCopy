<p align="center">
  <img src="docs/hero.png" alt="iCopy — clipboard history in a Liquid Glass popover" width="720">
</p>

<h1 align="center">iCopy</h1>

<p align="center">
  A clipboard manager for macOS, built with Liquid Glass.<br>
  Native, tiny, and completely private.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26%2B-blue" alt="macOS 26+">
  <img src="https://img.shields.io/badge/Swift-SwiftUI%20%2B%20AppKit-orange" alt="Swift">
  <img src="https://img.shields.io/badge/dependencies-zero-brightgreen" alt="Zero dependencies">
  <img src="https://img.shields.io/badge/license-MIT-lightgrey" alt="MIT">
</p>

---

Copy anything, anywhere. Press **⌘⇧V** and it's all there — searchable, pinnable, and rendered in Apple's Liquid Glass design language on macOS Tahoe.

<p align="center">
  <img src="docs/demo.gif" alt="iCopy demo" width="480">
</p>

## Features

- **Everything you copy, kept** — text, links, images, and files, with a thumbnail or preview for each
- **⌘⇧V from any app** — global hotkey via Carbon, so it needs *no* Accessibility permission
- **Search & filter** — type to search, or flick between All / Text / Links / Images / Files chips
- **Pinning** — keep the things you paste every day; pinned clips survive history limits and "clear"
- **Source app attribution** — every clip remembers which app it came from
- **Keyboard-first** — ↑↓ to navigate, ⏎ to copy, ⌘P to pin, ⌘⌫ to delete, Esc to dismiss
- **Paste-on-select** *(optional)* — iCopy can press ⌘V into the app you came from
- **Launch at login**, pause capturing, configurable history limit (50–500 clips)

## Install

Requires **macOS 26 (Tahoe)** and Xcode 26 to build:

```bash
git clone <this-repo>
cd iCopy
xcodebuild -project iCopy.xcodeproj -scheme iCopy -configuration Release build
```

Or open `iCopy.xcodeproj` in Xcode and hit **⌘R**. iCopy lives in your menu bar — there's no Dock icon.

## Shortcuts

| Key | Action |
| --- | --- |
| ⌘⇧V | Open iCopy from anywhere |
| type | Search |
| ↑ ↓ | Move selection |
| ⏎ | Copy selected clip (and optionally paste) |
| ⌘P | Pin / unpin |
| ⌘⌫ | Delete |
| Esc | Dismiss |

Right-click the menu bar icon for pause, settings, and quit.

## Design

iCopy is a small showcase of the [Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/liquid-glass) design language introduced with macOS Tahoe:

- The search field and filter chips are real `glassEffect` surfaces inside a `GlassEffectContainer`, so neighboring glass merges and morphs as the selection moves
- Footer controls use the native `.glass` button style
- Content stays content: rows highlight with plain materials, keeping glass for the controls layer, per the HIG
- Motion uses SwiftUI spring animations (`.snappy`) throughout

No fake blurs, no screenshots of glass — it's the real API, which also means it adapts automatically to light/dark, accent color, and Reduce Transparency.

## Performance

Measured on an Apple Silicon Mac running macOS 26.2, Release build:

| Metric | Value |
| --- | --- |
| Idle CPU | 0.0% (30 ms of CPU over a 60 s sample) |
| Memory footprint at launch | ~16 MB (`footprint`) |
| After 40 captures + 16 popover cycles | ~41 MB, returns to 0.0% CPU |
| `leaks` after that stress | **0 leaks, 0 bytes** |

How it stays that way:

- The pasteboard has no change notification API, so iCopy polls `changeCount` — a single integer compare — on a `DispatchSourceTimer` with 150 ms leeway so the kernel can coalesce wakeups
- Images are stored on disk as PNG; the UI only ever decodes an ImageIO-downsampled thumbnail (≤512 px), cached in an `NSCache`
- History is a JSON index written atomically with a debounce, off the main thread
- Rows are `LazyVStack`-rendered; thumbnails load asynchronously

## Privacy

- Everything stays on your Mac: `~/Library/Containers/com.pratham.iCopy` — nothing is ever sent anywhere
- Content that password managers mark as concealed (`org.nspasteboard.ConcealedType`) is **never** recorded, and transient content is skipped
- Copies larger than 1 MB of text are ignored rather than truncated, so a re-paste can never hand you corrupted data
- The app is sandboxed

## Architecture

```
iCopy/
├── iCopyApp.swift          App entry point
├── AppDelegate.swift       Status item, popover, settings window, auto-paste
├── ClipboardStore.swift    Capture pipeline, dedupe, pinning, eviction, persistence
├── PasteboardWatcher.swift changeCount polling with timer coalescing
├── HistoryStorage.swift    JSON index, image originals + thumbnails, RTF sidecars
├── HotKey.swift            Carbon ⌘⇧V hotkey (no Accessibility needed)
├── ClipboardItem.swift     Model
├── HistoryView.swift       Liquid Glass popover UI
├── HistoryRowView.swift    Rows, thumbnails, hover actions
├── SettingsView.swift      Launch at login, limits, auto-paste
└── TestHooks.swift         Distributed-notification hooks (only with --test-hooks)
```

Duplicate detection hashes content with SHA-256, so re-copying something old just promotes it to the top — including images. History from the pre-rewrite version of iCopy is migrated automatically on first launch.

## Contributing

Issues and PRs are welcome. Keep it lean: the whole app is ~1,500 lines with zero dependencies, and we'd like it to stay that way.

## License

[MIT](LICENSE) © Pratham Patel
