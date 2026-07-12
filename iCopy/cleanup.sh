#!/bin/bash

echo "🧹 Cleaning up iCopy project..."
echo ""

# Remove all debug/development documentation files
echo "Removing debug files..."
rm -f "COMPLETE_IMAGE_SUMMARY.md"
rm -f "DEBUG_NO_LOGS.md"
rm -f "FINAL_BUILD_SUCCESS.md"
rm -f "IMAGE_PREVIEW_UPDATE.md"
rm -f "IMAGE_FEATURE_SUMMARY.md"
rm -f "IMAGE_STORAGE_IMPLEMENTATION.md"
rm -f "MENUBAR_SETUP.md"
rm -f "QUICK_START.md"
rm -f "QUICKSTART.md"
rm -f "SCREENSHOT_DEBUG_GUIDE.md"
rm -f "SCREENSHOT_FIX.md"
rm -f "VIEWMODEL_FIX_FINAL.md"
rm -f "VISUAL_DIFF.md"
rm -f "DISABLE_SANDBOX.md"
rm -f "NATIVE_SCREENSHOT_MONITORING.md"
rm -f "SIMPLE_SOLUTION.md"
rm -f "EASY_SETUP_MENU.md"
rm -f "READY_TO_PUSH.md"
rm -f "SETUP.md"
rm -f "README 2.md"
rm -f "README 3.md"
rm -f "CHANGELOG 2.md"

# Rename README if needed
if [ -f "README 3.md" ]; then
    mv "README 3.md" "README.md"
fi

# Keep only essential files
echo ""
echo "✅ Cleanup complete!"
echo ""
echo "📁 Files kept:"
echo "  - Source code (*.swift)"
echo "  - README.md"
echo "  - LICENSE"
echo "  - CONTRIBUTING.md"
echo "  - CHANGELOG.md"
echo "  - ISSUES.md"
echo "  - .gitignore"
echo "  - Setup scripts"
echo ""
echo "🗑️  Removed all debug/development docs"
echo ""
echo "Ready to push! 🚀"
