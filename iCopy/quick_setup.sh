#!/bin/bash
# Quick command to set everything up at once

echo "🚀 iCopy - One-Command Setup"
echo "=============================="
echo ""

# Make scripts executable
echo "📝 Making scripts executable..."
chmod +x setup_repo.sh create_issues.sh

echo "✅ Scripts ready!"
echo ""
echo "Now run these two commands:"
echo ""
echo "1. ./setup_repo.sh"
echo "   (Creates GitHub repository and pushes code)"
echo ""
echo "2. ./create_issues.sh YOUR_GITHUB_USERNAME"
echo "   (Creates all feature issues)"
echo ""
echo "That's it! 🎉"
