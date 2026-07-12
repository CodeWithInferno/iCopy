# GitHub Setup & Push Script

Follow these steps to set up your GitHub repository:

## 1. Create GitHub Repository

Go to https://github.com/new and create a new repository:
- **Name**: `iCopy`
- **Description**: `A powerful, native macOS clipboard manager with image support, smart features, and beautiful UI`
- **Public** repository
- Do NOT initialize with README (we already have one)
- Do NOT add .gitignore (we have one)
- Do NOT add license (we have MIT)

## 2. Initialize Git (if not already done)

```bash
cd /path/to/iCopy
git init
```

## 3. Add All Files

```bash
git add .
```

## 4. Create Initial Commit

```bash
git commit -m "Initial commit: iCopy v1.0.0

Features:
- Clipboard history (50 items)
- Image support with thumbnails
- Screenshot detection
- Search functionality
- Keyboard navigation
- Quick Look preview
- Global hotkey (⌘⇧V)
- Menu bar integration
- One-click screenshot setup

This is the first public release of iCopy!
"
```

## 5. Add Remote Repository

Replace `YOUR_USERNAME` with your GitHub username:

```bash
git remote add origin https://github.com/YOUR_USERNAME/iCopy.git
```

## 6. Push to GitHub

```bash
git branch -M main
git push -u origin main
```

## 7. Create GitHub Issues

Now go to your GitHub repository and create issues from the `ISSUES.md` file.

### Quick Issue Creation

Copy each issue from `ISSUES.md` and paste into GitHub's "New Issue" page.

**Recommended order:**

1. **Issue #2**: Pinned Items (High Priority, Easy)
2. **Issue #4**: Favorites (High Priority, Easy)
3. **Issue #1**: Smart Categories (Medium)
4. **Issue #3**: Text Transformations (Medium)
5. **Issue #5**: Duplicate Detection (Medium)
6. Continue with others...

### Adding Labels

Create these labels in your repository:
- `enhancement` (green)
- `feature` (blue)
- `bug` (red)
- `documentation` (yellow)
- `good first issue` (purple)
- `help wanted` (orange)
- `high-priority` (red)
- `advanced` (dark blue)
- `ui` (pink)
- `security` (red)
- `performance` (yellow)

## 8. Set Up GitHub Actions (Optional)

Create `.github/workflows/build.yml`:

```yaml
name: Build

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]

jobs:
  build:
    runs-on: macos-13
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Build
      run: |
        xcodebuild -scheme iCopy -configuration Release build
    
    - name: Run Tests
      run: |
        xcodebuild -scheme iCopy -configuration Release test
```

## 9. Add Topics to Repository

In GitHub repository settings, add these topics:
- `macos`
- `swift`
- `swiftui`
- `clipboard`
- `clipboard-manager`
- `productivity`
- `screenshot`
- `utility`
- `menu-bar-app`
- `open-source`

## 10. Create First Release

Go to "Releases" → "Create a new release":
- **Tag**: `v1.0.0`
- **Title**: `iCopy v1.0.0 - First Release`
- **Description**: Copy from `CHANGELOG.md`
- Attach built app (if available)

## 11. Enable Discussions

In repository Settings:
- Check "Discussions"
- Create categories:
  - 💡 Ideas
  - 🙏 Q&A
  - 📣 Announcements
  - 🎉 Show and tell

## 12. Update README

Replace `yourusername` with your actual GitHub username in:
- `README.md`
- All issue templates
- All documentation

## 13. Add Repository Features

In repository Settings → General:
- ✅ Issues
- ✅ Discussions
- ✅ Projects (for roadmap)
- ✅ Wiki (for detailed docs)

## 14. Pin Repository

Pin the repository to your GitHub profile for visibility!

## 15. Share!

Share your project:
- Twitter/X
- Reddit (r/macapps, r/swift)
- Hacker News
- Product Hunt
- macOS communities

---

## Quick Copy Commands

```bash
# All in one go:
cd /path/to/iCopy
git init
git add .
git commit -m "Initial commit: iCopy v1.0.0"
git remote add origin https://github.com/YOUR_USERNAME/iCopy.git
git branch -M main
git push -u origin main
```

---

## After Pushing

### Immediate Actions:
1. Create at least 5 issues (from ISSUES.md)
2. Add labels
3. Add topics
4. Create v1.0.0 release
5. Enable Discussions

### Soon:
1. Create GitHub project board
2. Add screenshots to README
3. Create demo GIF/video
4. Write blog post
5. Share on social media

---

**Need help?** Check [GitHub's documentation](https://docs.github.com/en/get-started/quickstart/create-a-repo)
