# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.1.0] - 2026-12-19

### Added

- When a Markdown file with the same name already exists, the app asks whether to replace it or keep both
  (the new file becomes `name (2).md`). The save sheet also offers *Keep both* or *Replace* as a fixed choice.
  An existing file is replaced only after the new conversion succeeds, so a failed conversion never loses it.

## [1.0.0] - 2026-12-18

First public release, for macOS 14 and later.

### Added

- Convert files and whole folders by drag and drop, from the Dock icon or with ⌘O.
- Convert documents from links (⌘L or drag from the browser) and from the clipboard (⇧⌘V).
- All file extensions supported by anydoc 0.2.5.
- Save options at every conversion: a chosen folder, optionally recreating the folder structure, or next to
  each original file. Existing files are never overwritten.
- Conversion queue with three parallel jobs, Play and Pause for batches of more than 10 files.
- OCR for scanned PDFs: on the Mac with Apple Vision, or through Firecrawl Parse.
- Firecrawl settings: parse mode, API key in the Keychain, custom server.
- anydoc installation check with a link to its GitHub page.
- Light, dark and automatic appearance.
- Interface in English, Italian, Spanish, French, German, Portuguese (Brazil), Russian and Chinese (Simplified),
  from gettext `.po` files. Extra or updated `.po` files can be added by users without rebuilding the app.
- Local OCR recognises the interface and macOS languages.
- Universal app for Apple silicon and Intel Macs.
- App icon: a document with an "N" and the Markdown down arrow.
