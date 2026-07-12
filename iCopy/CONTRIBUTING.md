# Contributing to iCopy

First off, thank you for considering contributing to iCopy! 🎉

## Code of Conduct

Be respectful, kind, and constructive. We're all here to make macOS clipboard management better!

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check the existing issues to avoid duplicates.

**When submitting a bug report, include:**
- macOS version
- iCopy version
- Steps to reproduce
- Expected behavior
- Actual behavior
- Screenshots (if applicable)
- Console logs (if available)

### Suggesting Features

We love feature suggestions! Before creating a feature request:
- Check if it's already suggested
- Explain the use case
- Describe the expected behavior
- Add mockups if possible

### Pull Requests

1. **Fork** the repo
2. **Create a branch**: `feature/your-feature-name`
3. **Make your changes**
4. **Test thoroughly**
5. **Commit** with clear messages
6. **Push** to your fork
7. **Open a PR** with description

## Development Setup

```bash
# Clone your fork
git clone https://github.com/YOUR-USERNAME/iCopy.git
cd iCopy

# Open in Xcode
open iCopy.xcodeproj

# Build and run
# Press ⌘R
```

## Code Style

- Use **Swift 6.0** syntax
- Follow Apple's **Swift API Design Guidelines**
- Add **comments** for complex logic
- Use **descriptive variable names**
- Keep functions **small and focused**

## Commit Messages

- Use present tense ("Add feature" not "Added feature")
- Use imperative mood ("Move cursor to..." not "Moves cursor to...")
- Limit first line to 72 characters
- Reference issues: `Fixes #123`

Examples:
```
Add pinned items feature (#45)
Fix crash when clearing history (#67)
Update README with installation steps
```

## Testing

Before submitting:
- [ ] Code builds without warnings
- [ ] No crashes or memory leaks
- [ ] Tested on macOS 13+
- [ ] All existing features still work

## Questions?

Open a [Discussion](https://github.com/yourusername/iCopy/discussions) or reach out in the issues!

Thank you for contributing! 🚀
