# 🚀 iCopy - Planned Features & Issues

This document lists all planned features for iCopy. Each feature will be tracked as a GitHub issue.

## 🎯 Priority Features

### P0 - Critical (Must Have)
- [x] Basic clipboard monitoring
- [x] Text history
- [x] Image support with thumbnails
- [x] Quick Look preview
- [x] Keyboard navigation
- [x] Search functionality
- [ ] App Store distribution (#TBD)
- [ ] Auto-update mechanism (#TBD)

### P1 - High Priority (Should Have)
1. **Smart Categories & Auto-Tagging** (#1)
   - Auto-detect URLs, emails, phone numbers
   - Color codes (hex, rgb)
   - Code snippets with syntax detection
   - Addresses and locations

2. **Pinned Items** (#2)
   - Pin important items to top
   - Never expire pinned items
   - Quick access with ⌘1-9 shortcuts

3. **Text Transformations** (#3)
   - UPPER/lower/Title Case
   - Remove line breaks
   - Trim whitespace
   - URL encode/decode
   - Base64 encode/decode

4. **Collections & Organization** (#4)
   - Create custom collections
   - Drag & drop organization
   - Tag system
   - Collection export/import

5. **OCR for Images** (#5)
   - Extract text from screenshots
   - Automatically detect text
   - Make extracted text searchable
   - Copy extracted text

### P2 - Medium Priority (Nice to Have)
6. **Snippets & Templates** (#6)
   - Save frequently used text
   - Variable support ({{name}}, {{date}})
   - Quick insert shortcuts
   - Snippet library

7. **Smart Paste Options** (#7)
   - Paste without formatting
   - Paste and match style
   - Paste as markdown
   - Sequential paste

8. **Rich Previews** (#8)
   - URL: Webpage preview
   - Code: Syntax highlighting
   - JSON: Pretty print
   - CSV: Table view
   - Markdown: Rendered view

9. **Multi-Selection** (#9)
   - Select multiple items (⌘-click)
   - Bulk operations
   - Combine items
   - Batch delete

10. **Export Options** (#10)
    - Export to JSON/CSV/TXT
    - Share via AirDrop
    - Save to file
    - Email selection

### P3 - Low Priority (Future)
11. **iCloud Sync** (#11)
    - Sync between Macs
    - Universal clipboard with history
    - QR code sharing to iOS

12. **Security Features** (#12)
    - Password detection & masking
    - Encrypted secure items
    - Auto-clear sensitive data
    - Exclude specific apps

13. **Statistics & Insights** (#13)
    - Most copied text
    - Most active apps
    - Usage patterns
    - Time-based analytics

14. **Keyboard Maestro Integration** (#14)
    - Trigger workflows
    - Custom actions
    - Automation rules

15. **Advanced Search** (#15)
    - Regex support
    - Fuzzy search
    - Filter by app
    - Date range filter

## 🐛 Known Issues

### High Priority Bugs
- [ ] App Sandbox blocks screenshot file detection (#16)
- [ ] Quick Look doesn't work in sandboxed mode (#17)
- [ ] Memory leak with large images (#18)

### Medium Priority Bugs
- [ ] Search sometimes doesn't update immediately (#19)
- [ ] Panel position not saved between launches (#20)
- [ ] Thumbnail loading can be slow for large images (#21)

### Low Priority Bugs
- [ ] Layout recursion warning in console (#22)
- [ ] Footer hint text truncated on smaller screens (#23)

## 🎨 UI/UX Improvements

- [ ] Dark mode optimization (#24)
- [ ] Custom themes (#25)
- [ ] Animations & transitions (#26)
- [ ] Onboarding tutorial (#27)
- [ ] Keyboard shortcut customization UI (#28)
- [ ] Settings panel (#29)
- [ ] Menu bar icon options (#30)

## 📚 Documentation Needs

- [ ] Video tutorial (#31)
- [ ] Screenshots for README (#32)
- [ ] API documentation (#33)
- [ ] Architecture guide (#34)
- [ ] Plugin development guide (#35)

## 🔧 Technical Improvements

- [ ] Unit tests (#36)
- [ ] UI tests (#37)
- [ ] Performance profiling (#38)
- [ ] Memory optimization (#39)
- [ ] Code documentation (#40)
- [ ] SwiftLint integration (#41)
- [ ] CI/CD pipeline (#42)

## 💡 Community Requests

*This section will be updated with community feature requests*

## 📝 Notes

- Issues will be created on GitHub with proper labels
- Each issue will have detailed specifications
- PRs welcome for any feature!
- Check CONTRIBUTING.md before starting work

## 🏷️ Labels

- `enhancement` - New features
- `bug` - Something isn't working
- `documentation` - Documentation improvements
- `good first issue` - Good for newcomers
- `help wanted` - Extra attention needed
- `priority: high` - High priority
- `priority: medium` - Medium priority
- `priority: low` - Low priority

---

**Want to contribute?** Pick an issue and start coding! See CONTRIBUTING.md for guidelines.
