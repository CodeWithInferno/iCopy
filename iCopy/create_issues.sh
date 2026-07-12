#!/bin/bash

# Script to create GitHub issues for iCopy
# Usage: ./create_issues.sh YOUR_GITHUB_USERNAME

if [ -z "$1" ]; then
    echo "Usage: ./create_issues.sh YOUR_GITHUB_USERNAME"
    exit 1
fi

GITHUB_USERNAME=$1
REPO="iCopy"

echo "🚀 Creating GitHub issues for $GITHUB_USERNAME/$REPO"
echo ""

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    echo "❌ GitHub CLI (gh) is not installed."
    echo "Install it with: brew install gh"
    echo "Then run: gh auth login"
    exit 1
fi

# Check if authenticated
if ! gh auth status &> /dev/null; then
    echo "❌ Not authenticated with GitHub CLI."
    echo "Run: gh auth login"
    exit 1
fi

echo "✅ GitHub CLI is ready"
echo ""

# Feature Issues

echo "Creating feature issues..."

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Smart Categories & Auto-Tagging" \
    --label "enhancement,priority: high" \
    --body "## Feature Description
Auto-categorize clipboard items into smart categories for easier organization and search.

## Categories to Detect
- 📧 Emails (auto-detect email addresses)
- 🔗 URLs (web links)
- 📞 Phone numbers (various formats)
- 🎨 Colors (hex codes, rgb, hsl)
- 💻 Code snippets (detect language)
- 📍 Addresses (physical addresses)
- 💳 Credit cards (masked for security)

## Implementation
- Use regex patterns for detection
- Add category badges to UI
- Filter by category in search
- Auto-tag on clipboard capture

## UI Changes
- Category icons next to items
- Filter dropdown for categories
- Category statistics

## Priority
High - Makes searching much easier"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Pinned Items" \
    --label "enhancement,priority: high,good first issue" \
    --body "## Feature Description
Allow users to pin frequently used items to the top of the history.

## Features
- Pin/unpin with right-click or keyboard shortcut
- Pinned items stay at top
- Pinned items never expire
- Quick access with ⌘1-9 (first 9 pinned items)

## UI Changes
- Pin icon/button on items
- Visual separator between pinned and regular items
- Pinned section in history

## Implementation
- Add \`isPinned\` property to ClipboardItem
- Sort logic: pinned items first
- Persist pinned status
- Keyboard shortcuts (⌘1-9)

## Priority
High - Very useful for power users"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Text Transformations" \
    --label "enhancement,priority: high" \
    --body "## Feature Description
Quick text transformations for clipboard content.

## Transformations Needed
- **Case Changes**
  - UPPERCASE
  - lowercase
  - Title Case
  - camelCase
  - snake_case
  - kebab-case

- **Formatting**
  - Remove line breaks
  - Trim whitespace
  - Add/remove quotes
  - Add/remove brackets

- **Encoding**
  - URL encode/decode
  - Base64 encode/decode
  - HTML encode/decode
  - JSON escape/unescape

- **Utilities**
  - Count words/characters
  - Remove duplicates
  - Sort lines
  - Reverse text

## UI
- Right-click context menu
- Keyboard shortcuts
- Transform button in UI

## Implementation
- Create TransformationsEngine class
- Add context menu to items
- Preview before applying
- Undo support

## Priority
High - Developers love this feature"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Collections & Organization" \
    --label "enhancement,priority: high" \
    --body "## Feature Description
Organize clipboard items into collections/folders.

## Features
- Create custom collections (Work, Personal, Code, etc.)
- Drag & drop items into collections
- Tag system for cross-collection organization
- Collection-specific settings
- Import/export collections

## UI Changes
- Sidebar with collections list
- Collection badges on items
- Collection filter in search
- Collection management UI

## Implementation
- Collection data model
- Drag & drop support
- Persistence layer
- Export/import JSON format

## Use Cases
- Keep work items separate
- Organize by project
- Share collection with team
- Backup important items

## Priority
High - Essential for organization"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] OCR for Images" \
    --label "enhancement,priority: high" \
    --body "## Feature Description
Extract text from screenshot images using OCR.

## Features
- Automatic text extraction from screenshots
- Make extracted text searchable
- Copy extracted text separately
- Support multiple languages
- Confidence score display

## Implementation Options
1. **Vision Framework** (Native macOS)
   - Free, built-in
   - Good accuracy
   - Supports multiple languages

2. **Tesseract** (Open source)
   - Very accurate
   - More configuration options
   - Larger binary size

## UI Changes
- Show extracted text below image
- \"Copy Text\" button
- Text confidence indicator
- Language detection badge

## Technical Considerations
- Performance impact
- Memory usage with large images
- Background processing
- Progress indicator

## Priority
High - Killer feature that sets us apart

## Resources
- [Vision Framework Docs](https://developer.apple.com/documentation/vision)
- [Text Recognition Guide](https://developer.apple.com/documentation/vision/recognizing_text_in_images)"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Snippets & Templates" \
    --label "enhancement,priority: medium" \
    --body "## Feature Description
Save frequently used text as reusable snippets with variable support.

## Features
- Save text as named snippet
- Variable placeholders: {{name}}, {{date}}, {{company}}
- Quick insert with keyboard shortcut
- Snippet library/browser
- Categories for snippets
- Import/export snippets

## Variables Support
- {{date}} - Current date
- {{time}} - Current time
- {{name}} - User's name
- {{email}} - User's email
- {{clipboard}} - Current clipboard
- Custom variables

## UI
- Snippets tab/panel
- Insert snippet dropdown
- Snippet editor with preview
- Variable autocomplete

## Use Cases
- Email templates
- Code boilerplate
- Common responses
- Signatures
- Forms

## Priority
Medium - Very useful for repetitive tasks"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Smart Paste Options" \
    --label "enhancement,priority: medium" \
    --body "## Feature Description
Advanced paste options for different contexts.

## Paste Options
1. **Paste without Formatting**
   - Strip all formatting
   - Plain text only

2. **Paste and Match Style**
   - Match destination formatting
   - Adapt to context

3. **Paste as Markdown**
   - Convert to markdown syntax
   - Preserve structure

4. **Sequential Paste**
   - Paste multiple items in order
   - Useful for batch operations

5. **Paste with Delay**
   - Add delay between pastes
   - For automation

## Implementation
- Context menu for paste options
- Keyboard shortcuts
- Remember last used option
- Per-app paste preferences

## UI
- Paste options dropdown
- Preview before pasting
- Paste history

## Priority
Medium - Advanced feature for power users"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Rich Previews for Content Types" \
    --label "enhancement,priority: medium" \
    --body "## Feature Description
Enhanced previews for different content types.

## Preview Types

### URLs
- Webpage screenshot
- Title and description
- Favicon
- Open in browser button

### Code
- Syntax highlighting
- Language detection
- Line numbers
- Copy formatted code

### JSON
- Pretty print
- Syntax highlighting
- Validation
- Tree view

### CSV
- Table view
- Sortable columns
- Export options

### Markdown
- Rendered preview
- Split view (source/preview)
- Export as HTML/PDF

### Colors
- Color swatch
- Multiple formats (hex, rgb, hsl)
- Copy different formats

## Implementation
- Create preview renderers per type
- Lazy loading
- Cache rendered previews
- Export functionality

## Priority
Medium - Greatly improves UX"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Multi-Selection & Bulk Operations" \
    --label "enhancement,priority: medium,good first issue" \
    --body "## Feature Description
Select multiple clipboard items for bulk operations.

## Features
- ⌘-click to select multiple items
- Shift-click for range selection
- Select all (⌘A)
- Visual selection indicators

## Bulk Operations
- Delete selected items
- Copy all to new clipboard
- Export selected items
- Move to collection
- Tag multiple items
- Combine into one item

## UI Changes
- Selection checkboxes (on hover)
- Bulk action toolbar
- Selection counter
- \"Select All\" button

## Keyboard Shortcuts
- ⌘A - Select all
- ⌘D - Deselect all
- ⌘Click - Toggle selection
- Shift-Click - Range select

## Priority
Medium - Useful for managing large histories"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[FEATURE] Export & Share Options" \
    --label "enhancement,priority: medium" \
    --body "## Feature Description
Export and share clipboard items in various formats.

## Export Formats
- **JSON** - Full data with metadata
- **CSV** - Spreadsheet compatible
- **TXT** - Plain text list
- **HTML** - Formatted with previews
- **Markdown** - Structured format

## Share Options
- AirDrop to iOS/Mac
- Email selection
- Copy share link
- QR code for mobile
- Export to file

## Features
- Choose export format
- Filter what to export
- Date range selection
- Include/exclude images
- Compression options

## UI
- Export button in menu
- Share sheet integration
- Export history
- Import from file

## Priority
Medium - Important for backup and sharing"

echo ""
echo "✅ Feature issues created!"
echo ""
echo "Creating bug/improvement issues..."

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[BUG] App Sandbox blocks screenshot file detection" \
    --label "bug,priority: high" \
    --body "## Bug Description
When App Sandbox is enabled, the app cannot access screenshot files on Desktop.

## Current Workaround
Users must disable App Sandbox in Xcode project settings.

## Impact
- Cannot be distributed on Mac App Store with this limitation
- Less secure without sandbox

## Possible Solutions
1. Request Desktop folder access permission
2. Use security-scoped bookmarks
3. Monitor via different API
4. Focus on clipboard-based screenshots only (⌘⌃⇧4)

## Priority
High - Blocks App Store distribution"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[IMPROVEMENT] Add Settings/Preferences Panel" \
    --label "enhancement,priority: medium,good first issue" \
    --body "## Feature Description
Add a proper settings/preferences panel for configuration.

## Settings Needed
- **General**
  - Launch at login
  - History size limit
  - Hotkey customization

- **Appearance**
  - Theme (light/dark/auto)
  - Font size
  - Window size

- **Privacy**
  - Excluded apps
  - Auto-clear settings
  - Password masking

- **Advanced**
  - Monitoring interval
  - Storage location
  - Debug mode

## UI
- Settings window (⌘,)
- Tabbed interface
- Reset to defaults button
- Import/export settings

## Priority
Medium - Important for customization"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[IMPROVEMENT] Add Onboarding Tutorial" \
    --label "enhancement,priority: medium,good first issue" \
    --body "## Feature Description
Add a first-run onboarding tutorial to help new users.

## Tutorial Steps
1. Welcome screen
2. Grant permissions (Accessibility)
3. Setup screenshot detection
4. Show keyboard shortcuts
5. Demonstrate basic features
6. Tips & tricks

## UI
- Beautiful overlay tutorial
- Step-by-step guide
- Skip option
- Never show again checkbox
- Reopen from Help menu

## Content
- Interactive demos
- Animations
- Tooltips
- Video preview (optional)

## Priority
Medium - Improves first-time user experience"

gh issue create --repo "$GITHUB_USERNAME/$REPO" \
    --title "[IMPROVEMENT] Add Unit Tests" \
    --label "testing,priority: medium,good first issue,help wanted" \
    --body "## Description
Add comprehensive unit tests for core functionality.

## Areas to Test
1. **ClipboardManager**
   - Clipboard detection
   - History management
   - Persistence
   - Image storage

2. **ClipboardItem**
   - Data model
   - Encoding/decoding
   - Equality checks

3. **ClipboardHistoryViewModel**
   - Selection logic
   - Filtering
   - Navigation

## Testing Framework
- Swift Testing (native)
- XCTest (traditional)
- Quick/Nimble (BDD style)

## Coverage Goal
- Minimum 70% code coverage
- 100% for critical paths

## Priority
Medium - Important for stability

## Good First Issue
Perfect for contributors to learn the codebase!"

echo ""
echo "✅ All issues created successfully!"
echo ""
echo "🎉 Next steps:"
echo "1. Visit https://github.com/$GITHUB_USERNAME/$REPO/issues"
echo "2. Review and organize issues"
echo "3. Add milestones for version planning"
echo "4. Start working on issues!"
echo ""
echo "📚 Don't forget to:"
echo "- Update README.md with your username"
echo "- Add screenshots"
echo "- Set up GitHub Actions for CI/CD"
echo "- Create a project board"
echo ""
