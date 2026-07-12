# Contributing to iCopy

Thanks for helping! iCopy tries to be the kind of code you can read in one sitting: **zero dependencies, ~1,500 lines, no cleverness that doesn't pay rent.**

## Building

```bash
git clone <this-repo>
cd iCopy
xcodebuild -project iCopy.xcodeproj -scheme iCopy -configuration Release build
```

Requires macOS 26 (Tahoe) and Xcode 26. Open `iCopy.xcodeproj` and hit ⌘R for day-to-day work.

## Ground rules

- **No new dependencies.** AppKit + SwiftUI + the system frameworks cover a clipboard manager.
- **Don't regress the numbers.** Idle CPU stays ~0%, no leaks. After UI or store changes, run the app for a minute and check:
  ```bash
  ps -o %cpu=,rss= -p "$(pgrep -x iCopy)"
  leaks "$(pgrep -x iCopy)" | tail -3
  ```
- **Privacy is a feature.** Nothing leaves the machine; concealed/transient pasteboard types stay unrecorded. Treat any change to `capture(from:)` as security-sensitive.
- **Match the design language.** Liquid Glass for the controls layer, plain materials for content. If a native API exists, use it instead of imitating it.

## Testing without clicking around

Launch with test hooks and drive the app from a shell:

```bash
open build/DerivedData/Build/Products/Release/iCopy.app --args --test-hooks

# post distributed notifications (object is an optional string argument):
#   com.pratham.iCopy.test.toggle | copy <idx> | pin <idx> | delete <idx>
#   clear | seed | dump | search <text> | select <±1> | appearance <dark|light>
```

`dump` writes the current store state to the app container's `tmp/icopy-state.json` — useful for asserting captures end-to-end (`pbcopy`, wait ~0.5 s, dump, inspect).

## Pull requests

1. One change per PR, with the *why* in the description.
2. `xcodebuild … build` must pass with zero warnings.
3. If you touched capture, persistence, or eviction: describe how you verified it against the real pasteboard.

## Releases (maintainers)

Tag `v*` → the release workflow builds and drafts a GitHub release. Sign + notarize before publishing, then update `sha256` in `Casks/icopy.rb`.
