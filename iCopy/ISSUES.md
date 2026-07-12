# GitHub Issues - Complete List

Copy these to create GitHub issues after pushing to your repository.

---

## 🎯 Phase 1: Smart Features

### Issue #1: Smart Categories & Auto-Detection
**Labels:** `enhancement`, `feature`, `good first issue`

**Description:**
Automatically categorize clipboard items into smart categories for easier filtering and search.

**Categories to detect:**
- 📧 Emails (regex: email pattern)
- 🔗 URLs (starts with http/https)
- 📞 Phone numbers (various formats)
- 💳 Credit cards (masked for security)
- 🎨 Colors (hex codes: #RRGGBB)
- 📝 Code snippets (detect common patterns)
- 📍 Addresses (street addresses)

**Implementation ideas:**
- Add `category` property to `ClipboardItem`
- Create detection functions in `ClipboardManager`
- Add filter buttons/chips in UI
- Use SF Symbols for category icons

**Acceptance criteria:**
- [ ] Auto-detect at least 5 categories
- [ ] Show category icon next to items
- [ ] Add filter by category in UI
- [ ] Categories persist across restarts

---

### Issue #2: Pinned Items with ⌘Number Shortcuts
**Labels:** `enhancement`, `feature`, `high-priority`

**Description:**
Allow users to pin frequently used items to the top of the list with quick access shortcuts.

**Features:**
- Pin/unpin items (star icon)
- Pinned section at top
- Access with ⌘1 through ⌘9
- Persist pinned state

**Implementation ideas:**
- Add `isPinned: Bool` to `ClipboardItem`
- Add pin button to each row
- Separate pinned items in UI
- Register ⌘1-9 global hotkeys in `AppDelegate`

**Acceptance criteria:**
- [ ] Can pin/unpin items
- [ ] Pinned items show at top
- [ ] ⌘1-9 shortcuts work globally
- [ ] Visual indicator for pinned items
- [ ] Pinned state persists

---

### Issue #3: Text Transformations
**Labels:** `enhancement`, `feature`

**Description:**
Add right-click context menu with common text transformations.

**Transformations:**
- UPPERCASE / lowercase / Title Case / camelCase / snake_case
- Remove line breaks / Add line breaks
- Trim whitespace / Remove all spaces
- Add quotes / brackets / parentheses
- URL encode / decode
- Base64 encode / decode
- Escape / unescape characters
- Count words / characters / lines

**Implementation ideas:**
- Add context menu to `ClipboardItemRow`
- Create transformation functions
- Show count in menu
- Replace clipboard content after transform

**Acceptance criteria:**
- [ ] Right-click shows transform menu
- [ ] At least 10 transformations
- [ ] Transformed text replaces original
- [ ] Works on selected item
- [ ] Show character/word count

---

### Issue #4: Favorites/Starred Items
**Labels:** `enhancement`, `feature`

**Description:**
Mark important items as favorites for quick access.

**Features:**
- Star icon to mark favorites
- Filter to show only favorites
- Favorites never expire
- Quick toggle with hotkey

**Implementation ideas:**
- Add `isFavorite: Bool` to `ClipboardItem`
- Star button in UI (SF Symbol: star.fill)
- Filter button for favorites
- Keyboard shortcut (⌘D to favorite)

**Acceptance criteria:**
- [ ] Can star/unstar items
- [ ] Star icon visible
- [ ] Filter shows only favorites
- [ ] Favorites persist forever
- [ ] Keyboard shortcut works

---

### Issue #5: Duplicate Detection & Merging
**Labels:** `enhancement`, `feature`

**Description:**
Detect duplicate clipboard items and provide options to merge or highlight them.

**Features:**
- Highlight duplicates
- Show duplicate count
- Option to merge (keep latest)
- Smart deduplication on paste

**Implementation ideas:**
- Hash content for comparison
- Visual indicator for duplicates
- Context menu: "Remove duplicates"
- Setting to auto-deduplicate

**Acceptance criteria:**
- [ ] Detects exact duplicates
- [ ] Shows duplicate indicator
- [ ] Can manually remove duplicates
- [ ] Option to auto-deduplicate

---

## 🚀 Phase 2: Advanced Features

### Issue #6: Snippets & Templates
**Labels:** `enhancement`, `feature`, `advanced`

**Description:**
Save frequently used text as reusable snippets with variable support.

**Features:**
- Create/edit/delete snippets
- Variables: `{{name}}`, `{{date}}`, `{{company}}`
- Keyboard shortcuts for snippets
- Snippet library UI
- Import/export snippets

**Implementation ideas:**
- New `Snippet` model
- Snippet manager
- Variables parser
- Separate snippet view
- ⌘⇧S to save as snippet

**Acceptance criteria:**
- [ ] Can create snippets
- [ ] Variables work
- [ ] Quick access shortcuts
- [ ] Snippet library UI
- [ ] Import/export JSON

---

### Issue #7: Collections & Organization
**Labels:** `enhancement`, `feature`, `advanced`

**Description:**
Organize clipboard items into collections/folders.

**Features:**
- Create collections (Work, Personal, Code, etc.)
- Drag & drop to organize
- Collection switcher
- Collection-specific shortcuts
- Export entire collections

**Implementation ideas:**
- `Collection` model
- Sidebar with collections
- Drag & drop support
- Collection picker
- JSON export

**Acceptance criteria:**
- [ ] Can create collections
- [ ] Drag items to collections
- [ ] Switch between collections
- [ ] Visual organization
- [ ] Export/import collections

---

### Issue #8: OCR for Images (Text Extraction)
**Labels:** `enhancement`, `feature`, `advanced`, `help wanted`

**Description:**
Extract text from screenshot images using Vision framework.

**Features:**
- Automatic text extraction
- Show extracted text in preview
- Copy extracted text
- Search extracted text
- Multi-language support

**Implementation ideas:**
- Use `Vision` framework
- `VNRecognizeTextRequest`
- Background processing
- Cache extracted text
- Show in Quick Look

**Acceptance criteria:**
- [ ] Extracts text from images
- [ ] Shows extracted text
- [ ] Can copy extracted text
- [ ] Searchable text
- [ ] Works on existing images

---

### Issue #9: iCloud Sync
**Labels:** `enhancement`, `feature`, `advanced`, `help wanted`

**Description:**
Sync clipboard history across multiple Macs using iCloud.

**Features:**
- CloudKit integration
- Sync text items
- Sync images (with size limit)
- Conflict resolution
- Enable/disable per device

**Implementation ideas:**
- Use CloudKit
- CKRecord for items
- CKAsset for images
- Background sync
- Settings to enable/disable

**Acceptance criteria:**
- [ ] Syncs to iCloud
- [ ] Works across devices
- [ ] Handles conflicts
- [ ] Optional (can disable)
- [ ] Respects image size limits

---

### Issue #10: Rich Previews
**Labels:** `enhancement`, `feature`, `ui`

**Description:**
Enhanced previews for different content types.

**Preview types:**
- **URLs**: Show webpage title, favicon, description
- **Code**: Syntax highlighting
- **JSON**: Pretty print, validate, tree view
- **CSV**: Table view
- **Markdown**: Rendered preview
- **Colors**: Show color swatch

**Implementation ideas:**
- Preview component per type
- Use `WebKit` for URLs
- `Highlightr` for code
- Custom JSON viewer
- Markdown renderer

**Acceptance criteria:**
- [ ] URL previews with metadata
- [ ] Code syntax highlighting
- [ ] JSON tree view
- [ ] CSV table view
- [ ] Markdown rendering

---

## 💪 Phase 3: Power User Features

### Issue #11: Multi-Selection & Batch Operations
**Labels:** `enhancement`, `feature`, `advanced`

**Description:**
Select multiple items and perform batch operations.

**Features:**
- ⌘-click to select multiple
- Select all (⌘A)
- Batch delete
- Combine items
- Export selection
- Copy all to new clipboard

**Implementation ideas:**
- Selection state in ViewModel
- Checkbox in UI
- Batch action buttons
- Combine text with separator
- Export to file

**Acceptance criteria:**
- [ ] Can select multiple items
- [ ] Batch delete works
- [ ] Can combine items
- [ ] Export selection
- [ ] Clear visual feedback

---

### Issue #12: Export & Import
**Labels:** `enhancement`, `feature`

**Description:**
Export clipboard history and import from backups.

**Formats:**
- JSON (full data)
- CSV (text only)
- TXT (plain text)
- ZIP (with images)

**Features:**
- Export all or selection
- Import from file
- Merge or replace
- Schedule auto-backup

**Implementation ideas:**
- Export menu options
- File picker
- JSON encoder/decoder
- ZIP images with metadata
- Auto-backup to Documents

**Acceptance criteria:**
- [ ] Export to JSON/CSV/TXT
- [ ] Import from file
- [ ] Preserve images
- [ ] Merge options
- [ ] Auto-backup setting

---

### Issue #13: Statistics & Insights
**Labels:** `enhancement`, `feature`, `analytics`

**Description:**
Show usage statistics and insights.

**Stats to track:**
- Most copied text
- Most active apps
- Items per day/week/month
- Most used categories
- Storage size
- Average item length

**Implementation ideas:**
- Track metadata
- Charts view
- Core Data for analytics
- Charts framework
- Settings panel

**Acceptance criteria:**
- [ ] Tracks usage stats
- [ ] Visual charts
- [ ] Most used items
- [ ] App activity
- [ ] Storage info

---

### Issue #14: Automation & Workflows
**Labels:** `enhancement`, `feature`, `advanced`, `help wanted`

**Description:**
Automate actions based on clipboard content.

**Features:**
- Rules engine
- Triggers (on copy, on paste)
- Actions (transform, categorize, save)
- Shortcuts integration
- AppleScript support

**Implementation ideas:**
- Rules manager
- Trigger system
- Action handlers
- Shortcuts app integration
- AppleScript bridge

**Acceptance criteria:**
- [ ] Can create rules
- [ ] Triggers work
- [ ] Actions execute
- [ ] Shortcuts integration
- [ ] AppleScript support

---

### Issue #15: Security & Privacy
**Labels:** `enhancement`, `feature`, `security`

**Description:**
Enhanced security for sensitive data.

**Features:**
- Auto-detect passwords
- Mask sensitive data
- Secure/encrypted items
- Exclude specific apps
- Auto-clear after time
- Incognito mode

**Implementation ideas:**
- Password regex detection
- Encryption (CryptoKit)
- Excluded apps list
- Timer for auto-clear
- Secure indicator in UI

**Acceptance criteria:**
- [ ] Detects passwords
- [ ] Can encrypt items
- [ ] Exclude apps works
- [ ] Auto-clear setting
- [ ] Visual indicators

---

## 🎨 UI/UX Improvements

### Issue #16: Dark Mode Polish
**Labels:** `enhancement`, `ui`, `good first issue`

**Description:**
Ensure perfect dark mode support with all UI elements.

**Improvements:**
- Test all colors in dark mode
- Proper contrast ratios
- Smooth transitions
- Custom accent colors
- Match system appearance

---

### Issue #17: Animations & Transitions
**Labels:** `enhancement`, `ui`

**Description:**
Add smooth animations for better UX.

**Animations:**
- Item insertion
- Deletion with animation
- Smooth scrolling
- Hover effects
- Search filter animation

---

### Issue #18: Customizable UI
**Labels:** `enhancement`, `feature`, `ui`

**Description:**
Allow users to customize the interface.

**Customizations:**
- Window size
- Font size
- Accent color
- Item density (compact/normal/spacious)
- Show/hide elements

---

### Issue #19: Accessibility
**Labels:** `enhancement`, `accessibility`, `a11y`

**Description:**
Improve accessibility for all users.

**Features:**
- VoiceOver support
- Keyboard-only navigation
- High contrast mode
- Reduced motion
- Font scaling

---

### Issue #20: Localization
**Labels:** `enhancement`, `l10n`, `help wanted`

**Description:**
Add support for multiple languages.

**Languages to support:**
- English (default)
- Spanish
- French
- German
- Japanese
- Chinese
- More...

---

## 🐛 Bug Fixes & Improvements

### Issue #21: Performance Optimization
**Labels:** `bug`, `performance`

**Description:**
Optimize for large clipboard histories.

**Improvements:**
- Lazy loading
- Virtual scrolling
- Image thumbnail caching
- Database instead of UserDefaults
- Memory management

---

### Issue #22: Better Error Handling
**Labels:** `bug`, `enhancement`

**Description:**
Improve error handling and user feedback.

**Improvements:**
- User-friendly error messages
- Retry mechanisms
- Graceful degradation
- Error logging
- Crash reporting

---

## 📝 Documentation

### Issue #23: Video Tutorials
**Labels:** `documentation`, `help wanted`

**Description:**
Create video tutorials for key features.

**Videos:**
- Getting started
- Screenshot setup
- Keyboard shortcuts
- Advanced features
- Tips & tricks

---

### Issue #24: API Documentation
**Labels:** `documentation`

**Description:**
Document the codebase for contributors.

**Documentation:**
- Architecture guide
- API reference
- Code comments
- Contributing guide
- Development setup

---

## 🔮 Future Ideas

### Issue #25: iOS Companion App
**Labels:** `enhancement`, `feature`, `future`

**Description:**
Companion iOS app with sync.

**Features:**
- View clipboard history
- Sync via iCloud
- Universal clipboard+
- QR code sharing

---

### Issue #26: Browser Extension
**Labels:** `enhancement`, `feature`, `future`

**Description:**
Browser extension for Safari/Chrome.

**Features:**
- Access clipboard from browser
- Save web content
- Format web pages
- Quick snippets

---

### Issue #27: CLI Tool
**Labels:** `enhancement`, `feature`, `future`

**Description:**
Command-line interface for power users.

**Features:**
- Access from Terminal
- Pipe support
- Scripting support
- JSON output

---

## 📊 Total: 27 Issues

**By Priority:**
- 🔴 High: 5 issues
- 🟡 Medium: 15 issues
- 🟢 Low: 7 issues

**By Difficulty:**
- 🟢 Easy (Good First Issue): 3 issues
- 🟡 Medium: 18 issues
- 🔴 Hard: 6 issues

**By Category:**
- ✨ Features: 20 issues
- 🐛 Bugs: 2 issues
- 📝 Docs: 2 issues
- 🎨 UI/UX: 3 issues

---

Copy each issue above and create them on GitHub with appropriate labels!
