# 🚀 Quick Setup Guide for iCopy GitHub Repository

This guide will help you set up the iCopy GitHub repository in minutes!

## Prerequisites

1. **GitHub CLI** - Install if you haven't:
   ```bash
   brew install gh
   ```

2. **Authenticate with GitHub**:
   ```bash
   gh auth login
   ```

3. **Git** (comes with Xcode Command Line Tools)

## 🎯 Quick Setup (3 Steps)

### Step 1: Make Scripts Executable

```bash
chmod +x setup_repo.sh create_issues.sh
```

### Step 2: Create Repository

```bash
./setup_repo.sh
```

This will:
- Initialize git repository
- Create initial commit
- Create GitHub repository
- Push code to GitHub
- Set up branch protection (optional)

### Step 3: Create Issues

```bash
./create_issues.sh YOUR_GITHUB_USERNAME
```

Replace `YOUR_GITHUB_USERNAME` with your actual GitHub username.

This will create **15+ feature issues** for:
- Smart Categories
- Pinned Items
- Text Transformations
- Collections
- OCR
- And more!

## ✅ You're Done!

Visit your repository at:
```
https://github.com/YOUR_USERNAME/iCopy
```

## 🎨 Next Steps

### 1. Add Screenshots

Take screenshots of the app and add them to README:

```bash
# Create screenshots directory
mkdir -p screenshots

# Take screenshots (⌘⇧4)
# Save them to screenshots/

# Update README.md with image links
# Commit and push
git add screenshots/ README.md
git commit -m "Add screenshots"
git push
```

### 2. Add Repository Topics

Go to GitHub repository → About → Settings → Add topics:
- `macos`
- `clipboard-manager`
- `swift`
- `swiftui`
- `productivity`
- `open-source`
- `menubar-app`

### 3. Update README with Your Username

Replace `YOUR_USERNAME` in README.md:
```bash
sed -i '' 's/YOUR_USERNAME/your-actual-username/g' README.md
git add README.md
git commit -m "Update README with correct username"
git push
```

### 4. Star the Repository ⭐

Don't forget to star your own repository!

### 5. Create a Release

When ready:
```bash
gh release create v1.0.0 \
  --title "iCopy v1.0.0 - Initial Release" \
  --notes "First public release of iCopy!

Features:
- Clipboard monitoring
- Screenshot support
- Image previews
- Keyboard navigation
- Search functionality
- Persistent storage"
```

### 6. Set Up GitHub Pages (Optional)

For project documentation:
1. Go to repository Settings
2. Pages → Source → main branch
3. Choose /docs or root
4. Save

### 7. Add Collaborators (Optional)

```bash
gh api \
  --method PUT \
  -H "Accept: application/vnd.github+json" \
  repos/YOUR_USERNAME/iCopy/collaborators/COLLABORATOR_USERNAME
```

## 📊 Repository Statistics

After setup, your repo will have:
- ✅ Professional README
- ✅ MIT License
- ✅ Contributing guidelines
- ✅ Issue templates
- ✅ 15+ planned features
- ✅ Comprehensive documentation

## 🐛 Troubleshooting

### Issue: "gh: command not found"

Install GitHub CLI:
```bash
brew install gh
```

### Issue: "Authentication required"

Login to GitHub:
```bash
gh auth login
```

### Issue: "Repository already exists"

If you already created it manually:
```bash
git remote add origin git@github.com:YOUR_USERNAME/iCopy.git
git branch -M main
git push -u origin main
```

### Issue: Scripts not executable

```bash
chmod +x setup_repo.sh create_issues.sh
```

## 📚 Manual Setup Alternative

If you prefer manual setup:

1. **Create repository on GitHub**
   - Go to https://github.com/new
   - Name: iCopy
   - Public
   - Don't initialize with README

2. **Push code**
   ```bash
   git init
   git add .
   git commit -m "Initial commit"
   git branch -M main
   git remote add origin git@github.com:YOUR_USERNAME/iCopy.git
   git push -u origin main
   ```

3. **Create issues manually**
   - Copy content from ISSUES.md
   - Create each issue on GitHub

## 🎉 Success Checklist

- [ ] Repository created on GitHub
- [ ] Code pushed to main branch
- [ ] All documentation files present
- [ ] Issues created (15+)
- [ ] README updated with username
- [ ] Screenshots added
- [ ] Topics added to repository
- [ ] Repository starred
- [ ] License file present
- [ ] Contributing guide available

## 📞 Need Help?

- Create an issue in the repository
- Check CONTRIBUTING.md
- Review ISSUES.md

---

**Ready to ship! 🚀**

Your iCopy repository is now professional, well-documented, and ready for contributors!
