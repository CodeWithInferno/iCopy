# Contributing to iCopy

First off, thank you for considering contributing to iCopy! 🎉

## 📋 Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
- [Development Setup](#development-setup)
- [Pull Request Process](#pull-request-process)
- [Style Guidelines](#style-guidelines)

## 📜 Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Focus on what is best for the community
- Show empathy towards other community members

## 🤝 How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check existing issues. When creating a bug report, include:

- **Clear title and description**
- **Steps to reproduce**
- **Expected behavior**
- **Actual behavior**
- **macOS version**
- **Screenshots if applicable**

### Suggesting Features

Feature suggestions are tracked as GitHub issues. When creating a feature request:

- **Use a clear and descriptive title**
- **Provide detailed description**
- **Explain why this would be useful**
- **Include mockups if applicable**

### Pull Requests

1. Fork the repo and create your branch from `main`
2. Add tests if applicable
3. Update documentation
4. Ensure the code builds without warnings
5. Create a Pull Request

## 🛠️ Development Setup

### Prerequisites

- macOS 13.0 or later
- Xcode 15.0 or later
- Git

### Setup Steps

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/iCopy.git
cd iCopy

# Open in Xcode
open iCopy.xcodeproj

# Disable App Sandbox (for development)
# Target → Signing & Capabilities → Remove "App Sandbox"

# Build and run
⌘R
```

### Project Structure

```
iCopy/
├── AppDelegate.swift           # App lifecycle & global keyboard handling
├── ClipboardManager.swift      # Clipboard monitoring & storage
├── ClipboardItem.swift         # Data model
├── ClipboardHistoryView.swift  # Main UI (SwiftUI)
├── ClipboardHistoryViewModel.swift  # UI logic
└── ContentView.swift           # Root view
```

## 🔄 Pull Request Process

1. **Update the README** if needed
2. **Add comments** for complex logic
3. **Test thoroughly** on macOS 13.0+
4. **Follow Swift style guidelines**
5. **Update CHANGELOG** (if exists)
6. **Request review** from maintainers

### PR Checklist

- [ ] Code builds without warnings
- [ ] No compiler errors
- [ ] Tested on macOS 13.0+
- [ ] Documentation updated
- [ ] Comments added for complex code
- [ ] Follows Swift style guidelines

## 🎨 Style Guidelines

### Swift Code Style

```swift
// ✅ Good: Clear naming, proper spacing
func handleKeyboardEvent(_ event: NSEvent) -> Bool {
    let keyCode = Int(event.keyCode)
    
    switch keyCode {
    case 49: // Space bar
        showPreview()
        return true
    default:
        return false
    }
}

// ❌ Bad: Unclear naming, no spacing
func hke(_ e:NSEvent)->Bool{
    let k=Int(e.keyCode)
    switch k{case 49:sp();return true;default:return false}
}
```

### Naming Conventions

- **Variables**: `camelCase` (e.g., `clipboardManager`, `selectedItem`)
- **Functions**: `camelCase` (e.g., `showPanel()`, `handleKeyEvent()`)
- **Classes**: `PascalCase` (e.g., `ClipboardManager`, `AppDelegate`)
- **Constants**: `camelCase` (e.g., `maxHistoryItems`)

### Comments

```swift
// ✅ Good: Explains WHY
// Space bar (keyCode 49) opens Quick Look preview for images
// This uses macOS's native Preview.app for better user experience
if keyCode == 49 {
    showQuickLookPreview(for: selectedItem)
}

// ❌ Bad: States the obvious
// If key code is 49
if keyCode == 49 {
    showQuickLookPreview(for: selectedItem)
}
```

### SwiftUI Best Practices

- Use `@ObservedObject` for external state
- Use `@State` for local view state
- Extract complex views into separate structs
- Use computed properties for derived data

## 🧪 Testing

### Manual Testing Checklist

- [ ] Screenshot capture (⌘⇧4)
- [ ] Text copy/paste
- [ ] Image preview (Space)
- [ ] Keyboard navigation (↑↓)
- [ ] Search functionality
- [ ] App restart (persistence)
- [ ] Clear history
- [ ] Menu bar actions

### Test on Multiple macOS Versions

- macOS 13.0 (Ventura)
- macOS 14.0 (Sonoma)
- macOS 15.0+ (Sequoia)

## 📚 Resources

- [Swift Style Guide](https://google.github.io/swift/)
- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [AppKit Documentation](https://developer.apple.com/documentation/appkit)

## 💡 Feature Development

### Before Starting

1. Check if issue exists
2. Discuss approach in issue comments
3. Get feedback from maintainers
4. Fork and create feature branch

### While Developing

1. Write clean, documented code
2. Test thoroughly
3. Update documentation
4. Consider edge cases

### After Completion

1. Create Pull Request
2. Link related issues
3. Provide testing instructions
4. Respond to review feedback

## 🏆 Recognition

Contributors will be:
- Added to README
- Mentioned in release notes
- Thanked publicly

## ❓ Questions?

Feel free to:
- Create an issue
- Comment on existing issues
- Reach out to maintainers

---

Thank you for contributing to iCopy! 🚀
