#!/bin/bash

# Delete ALL markdown files except the ones we want to keep
echo "🗑️  Deleting junk files..."

find . -name "*.md" ! -name "README.md" ! -name "LICENSE" ! -name "CONTRIBUTING.md" ! -name "CHANGELOG.md" ! -name "ISSUES.md" -type f -delete

# Rename README 3.md to README.md if it exists
[ -f "README 3.md" ] && mv "README 3.md" README.md

echo "✅ Done! Only keeping:"
echo "   - README.md"
echo "   - LICENSE"
echo "   - CONTRIBUTING.md"
echo "   - CHANGELOG.md"
echo "   - ISSUES.md"
echo "   - .gitignore"
echo "   - All .swift files"
echo "   - This script"
echo ""
ls -la *.md 2>/dev/null || echo "Cleaned!"
