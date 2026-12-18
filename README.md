# AnyDoc Nice Gui

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange.svg)
![Windows & Linux: planned](https://img.shields.io/badge/Windows%20%26%20Linux-planned-yellow.svg)

A clean, native desktop app that converts Word, PowerPoint, Excel, OpenDocument, RTF, EPUB, CSV and PDF
files into GitHub-Flavored Markdown. Drop files, whole folders or links, paste from the clipboard, and get
`.md` files back, ready for notes, documentation or AI tools.

AnyDoc Nice Gui is a graphical front end for [**anydoc**](https://github.com/firecrawl/anydoc), the open-source
document-to-Markdown converter built by [Firecrawl](https://firecrawl.dev). It is an independent project:
see [Relationship with anydoc and Firecrawl](#relationship-with-anydoc-and-firecrawl).

> **Platforms:** available today for **macOS**. Versions for **Windows** and **Linux** are planned.

![AnyDoc Nice Gui main window](docs/screenshot-main.jpg)

## Highlights

- **Drag and drop** files and entire folders onto the window or the Dock icon, or choose them with ⌘O.
- **Links**: convert a document straight from a URL, or drag a link from your browser.
- **Clipboard**: convert files copied in Finder, links, or formatted text copied from Word, Pages or Mail.
  The Markdown goes straight back to the clipboard.
- **Every anydoc format**: 21 file extensions across documents, presentations, spreadsheets, PDF and EPUB.
- **You decide where files go**, at every conversion: a folder of your choice (optionally mirroring the
  original folder structure) or next to each original file.
- **Never overwrites**: if `report.md` exists, the new file becomes `report (2).md`.
- **A real queue**: three conversions at a time, Play and Pause for large batches, per-file status and errors.
- **Scanned PDFs**: OCR **on your Mac** with Apple's Vision framework, or through Firecrawl Parse if you choose to.
- **Private by default**: everything runs locally unless you explicitly pick an online service.
- Light, dark or automatic appearance. English and Italian interface.

## Requirements

| | |
|---|---|
| Operating system | macOS 14 Sonoma or later (Apple silicon or Intel) |
| anydoc | installed separately with Node.js (see below) |
| To build from source | Xcode 15+ or the Xcode Command Line Tools (Swift 5.9) |

## Installation

### 1. Install anydoc

AnyDoc Nice Gui does the interface; the conversion itself is done by the anydoc command-line tool, which you
install once with [Node.js](https://nodejs.org):

```bash
npm install -g @firecrawl/anydoc
```

Check it with `anydoc --version`. If anydoc is missing, the app tells you, shows the command to copy and
links to its GitHub page. Once installed, click **Check again**: no restart needed.

### 2. Build the app

There are no prebuilt releases yet. The app is a Swift package with no third-party dependencies:

```bash
git clone https://github.com/critrip/anydoc-nice-gui.git
cd anydoc-nice-gui
./build.sh
```

This creates `AnyDoc Nice Gui.app` in the project folder. Move it to `/Applications` if you like.
You can also double-click `Build.command` in Finder.

The app is signed ad hoc, not notarised: the first time, macOS may block it. Right-click the app, choose
**Open**, then confirm.

## Usage

1. **Add documents**: drop files, folders or links on the window, click **Choose files or folders…**,
   **Paste** or **Link**.
2. **Choose where to save** the Markdown:
   - **In a folder I choose**: type a path (`~` works) or click **Browse…**. The folder is created if needed.
     Turn on **Recreate the folder structure** to keep subfolders:
     `Clients/Quotes/offer.docx` → `<folder>/Clients/Quotes/offer.md`.
   - **Next to each original file**: each `.md` lands beside its source.
3. **Watch the queue**. Batches of more than 10 files wait for you to press **Convert N**. Each converted file
   has **Open**, **Copy Markdown** and **Show in Finder**.

![Where should the Markdown go?](docs/screenshot-save-options.jpg)

![Conversion queue](docs/screenshot-queue.jpg)

### Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌘O | Convert files or folders |
| ⌘L | Convert from a link |
| ⇧⌘V | Convert the clipboard |
| ⌘↩ | Start or pause the queue |
| ⌘⌫ | Clear finished items |
| ⇧⌘D | Open the last destination folder |
| ⌘, | Settings |

## Supported formats

AnyDoc Nice Gui accepts every extension anydoc recognises. anydoc detects the real format from the file's
content; other files in a dropped folder are listed as *skipped*, and hidden files and Office lock files
(`~$…`) are ignored.

| Kind | Extensions |
|---|---|
| Documents | `doc` `docx` `docm` `odt` `rtf` |
| Presentations | `ppt` `pptx` `pptm` `pps` `ppsx` `ppsm` `pot` `odp` |
| Spreadsheets | `xls` `xlsx` `xlsm` `xlsb` `ods` `csv` |
| Other | `pdf` `epub` |

Links must point to a document file. Web pages are not supported: anydoc converts documents, not websites.

## Scanned PDFs and OCR

anydoc reads the text layer of a PDF. A scanned PDF is made of images and has no text, so anydoc rejects it.
Choose how the app handles those pages, at the bottom of the window or in Settings:

| OCR mode | What happens | Data leaves your Mac? |
|---|---|---|
| **Off** | Scanned PDFs are marked as errors. | No |
| **On this Mac** (default) | Apple's Vision framework reads the text locally (English and Italian). | No |
| **Firecrawl** | `anydoc --ocr hosted` sends the whole PDF to [Firecrawl Parse](https://firecrawl.dev/parse). | **Yes** |

For Firecrawl, Settings let you choose the parse mode (`auto`, `fast`, `ocr`), add an optional API key
(stored in the macOS Keychain, passed to anydoc through the environment) and point to a self-hosted Firecrawl
server. Without a key, Firecrawl works with rate limits; see
[Firecrawl's rate limits](https://docs.firecrawl.dev/rate-limits).

The first local OCR on a Mac can take a minute while macOS loads its text-recognition model; after that it
takes about a second per page.

## Privacy

- Conversions run **locally** with anydoc. Local OCR runs locally with Apple Vision.
- The only network access happens when **you** ask for it: downloading a document from a link, or choosing
  **Firecrawl** as OCR mode.
- **Firecrawl is never remembered**: every time the app starts, OCR is back to *Off* or *On this Mac*.
- The app has no analytics, no telemetry and no accounts.

## Roadmap

- [x] macOS app
- [ ] Prebuilt, notarised macOS releases
- [ ] Windows version
- [ ] Linux version

Platform-specific code lives in `Sources/AnyDocNiceGui/Platform/`, separate from the conversion logic,
to make the ports easier.

## Project layout

```
Sources/AnyDocNiceGui/
  Core/       queue, jobs, anydoc CLI, localization
  Platform/   AppKit, Keychain, clipboard, appearance, local OCR (Vision)
  UI/         SwiftUI views and styles
Resources/    app icon
build.sh      release build and .app packaging
```

## Relationship with anydoc and Firecrawl

AnyDoc Nice Gui is an **independent, unofficial** project. It is **not affiliated with, endorsed by or
sponsored by Firecrawl**. "Firecrawl" and "anydoc" are names of their respective owners and are used here only
to describe what this app works with.

- **anydoc is not included** in this repository or in the app. You install it yourself from npm, and the app
  runs the `anydoc` command on your Mac.
- anydoc is released by Firecrawl under the [MIT License](https://github.com/firecrawl/anydoc/blob/main/LICENSE).
  Its license applies to anydoc; this repository's license applies to AnyDoc Nice Gui.
- **Firecrawl Parse** is an online service. If you use it through the Firecrawl OCR mode, Firecrawl's own terms
  and privacy policy apply.

## License

AnyDoc Nice Gui is released under the [MIT License](LICENSE).

Copyright © 2026 @CriTrip.
