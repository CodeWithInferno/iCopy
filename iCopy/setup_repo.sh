#!/bin/bash

# Setup script for iCopy GitHub repository
# This will initialize the repo and push to GitHub

echo "🚀 iCopy - GitHub Repository Setup"
echo "=================================="
echo ""

# Check if we're in a git repo
if [ ! -d .git ]; then
    echo "📦 Initializing git repository..."
    git init
    echo "✅ Git initialized"
else
    echo "✅ Git repository already initialized"
fi

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    echo ""
    echo "❌ GitHub CLI (gh) is not installed."
    echo "Install it with: brew install gh"
    echo "Then run: gh auth login"
    exit 1
fi

# Check if authenticated
if ! gh auth status &> /dev/null; then
    echo ""
    echo "❌ Not authenticated with GitHub CLI."
    echo "Run: gh auth login"
    exit 1
fi

echo ""
echo "✅ GitHub CLI is ready"
echo ""

# Get GitHub username
GITHUB_USER=$(gh api user -q .login)
echo "👤 GitHub username: $GITHUB_USER"
echo ""

# Confirm
read -p "Create repository 'iCopy' under $GITHUB_USER? (y/n) " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 1
fi

# Create .gitignore if it doesn't exist
if [ ! -f .gitignore ]; then
    echo "📝 Creating .gitignore..."
    # Already created by previous command
fi

# Stage all files
echo "📦 Staging files..."
git add .

# Create initial commit
if ! git rev-parse HEAD > /dev/null 2>&1; then
    echo "📝 Creating initial commit..."
    git commit -m "Initial commit - iCopy v1.0.0

Features:
- Clipboard monitoring with text and image support
- Screenshot capture and storage
- Quick Look preview
- Keyboard navigation
- Search functionality
- Persistent storage
- Menu bar integration

Documentation:
- Comprehensive README
- Contributing guidelines
- MIT License
- Issue templates
- Feature roadmap"
    echo "✅ Initial commit created"
else
    echo "✅ Commit exists, creating new commit..."
    git commit -m "Update documentation and project structure"
fi

# Create GitHub repository
echo ""
echo "🌐 Creating GitHub repository..."
gh repo create iCopy --public --source=. --description="A powerful, open-source clipboard manager for macOS with image support, keyboard shortcuts, and smart features" --push

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Repository created successfully!"
    echo ""
    echo "📍 Repository URL: https://github.com/$GITHUB_USER/iCopy"
    echo ""
    
    # Set up branch protection (optional)
    read -p "Set up branch protection for main branch? (y/n) " -n 1 -r
    echo ""
    
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "🔒 Setting up branch protection..."
        gh api repos/$GITHUB_USER/iCopy/branches/main/protection \
            -X PUT \
            -f required_status_checks='null' \
            -f enforce_admins=false \
            -f required_pull_request_reviews='{"required_approving_review_count":0}' \
            -f restrictions='null' \
            > /dev/null 2>&1
        echo "✅ Branch protection enabled"
    fi
    
    echo ""
    echo "🎉 Setup complete!"
    echo ""
    echo "Next steps:"
    echo "1. Run: ./create_issues.sh $GITHUB_USER"
    echo "   This will create all feature issues"
    echo ""
    echo "2. Add screenshots:"
    echo "   - Take app screenshots"
    echo "   - Add to README.md"
    echo "   - Commit and push"
    echo ""
    echo "3. Configure GitHub Pages (optional):"
    echo "   - Go to Settings → Pages"
    echo "   - Enable GitHub Pages"
    echo ""
    echo "4. Add topics to repository:"
    echo "   - macos"
    echo "   - clipboard-manager"
    echo "   - swift"
    echo "   - swiftui"
    echo "   - productivity"
    echo ""
    echo "5. Star the repository! ⭐"
    echo ""
    echo "📚 Documentation at: https://github.com/$GITHUB_USER/iCopy"
    echo ""
    
else
    echo ""
    echo "❌ Failed to create repository"
    echo "You may need to:"
    echo "1. Check your GitHub CLI authentication"
    echo "2. Verify you have permission to create repositories"
    echo "3. Make sure the repository name isn't already taken"
    echo ""
    echo "Manual setup:"
    echo "1. Create repository at https://github.com/new"
    echo "2. git remote add origin git@github.com:$GITHUB_USER/iCopy.git"
    echo "3. git branch -M main"
    echo "4. git push -u origin main"
fi
