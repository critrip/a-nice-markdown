# A Nice Markdown

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Platform: macOS 14+](https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg)
![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange.svg)
![Windows & Linux: planned](https://img.shields.io/badge/Windows%20%26%20Linux-planned-yellow.svg)

A clean, native desktop app that converts Word, PowerPoint, Excel, OpenDocument, RTF, EPUB, CSV and PDF
files into GitHub-Flavored Markdown. Drop files, whole folders or links, paste from the clipboard, and get
`.md` files back, ready for notes, documentation or AI tools.

A Nice Markdown is a graphical front end for [**anydoc**](https://github.com/firecrawl/anydoc), the open-source
document-to-Markdown converter built by [Firecrawl](https://firecrawl.dev). It is an independent project:
see [Relationship with anydoc and Firecrawl](#relationship-with-anydoc-and-firecrawl).

> **Platforms:** available today for **macOS**. Versions for **Windows** and **Linux** are planned.

![A Nice Markdown main window](docs/screenshot-main.jpg)

## Highlights

- **Drag and drop** files and entire folders onto the window or the Dock icon, or choose them with ⌘O.
- **Links**: convert a document straight from a URL, or drag a link from your browser.
- **Clipboard**: convert files copied in Finder, links, or formatted text copied from Word, Pages or Mail.
  The Markdown goes straight back to the clipboard.
- **Every [anydoc](https://github.com/firecrawl/anydoc) format**: 21 file extensions across documents, presentations, spreadsheets, PDF and EPUB.
- **You decide where files go**, at every conversion: a folder of your choice (optionally mirroring the
  original folder structure) or next to each original file.
- **Existing files**: if `report.md` is already there, the app asks whether to replace it or keep both (the new one becomes `report (2).md`). You can also pick *Keep both* or *Replace* once and for all in the save sheet. A file is replaced only after its new conversion succeeds.
- **A real queue**: three conversions at a time, Play and Pause for large batches, per-file status and errors.
- **Scanned PDFs**: OCR **on your Mac** with Apple's Vision framework, or through Firecrawl Parse if you choose to.
- **Private by default**: everything runs locally unless you explicitly pick an online service.
- Light, dark or automatic appearance.
- **8 languages**: English, Italian, Spanish, French, German, Portuguese, Russian and Chinese, from standard `.po`
  files that anyone can improve or extend. See [Languages](#languages).

## Requirements

| | |
|---|---|
| Operating system | macOS 14 Sonoma or later (Apple silicon or Intel) |
| [anydoc](https://github.com/firecrawl/anydoc) | installed separately with Node.js (see below) |
| To build from source | Xcode 15+ or the Xcode Command Line Tools (Swift 5.9) |

## Installation

### 1. Install anydoc

A Nice Markdown does the interface; the conversion itself is done by the
[anydoc](https://github.com/firecrawl/anydoc) command-line tool by Firecrawl, which you install once with
[Node.js](https://nodejs.org):

```bash
npm install -g @firecrawl/anydoc
```

Check it with `anydoc --version`. If anydoc is missing, the app tells you, shows the command to copy and
links to its GitHub page. Once installed, click **Check again**: no restart needed.

### 2. Download the app

Download `A-Nice-Markdown-<version>-macOS.zip` from the
[latest release](https://github.com/critrip/a-nice-markdown/releases/latest), unzip it and move
**A Nice Markdown** to your Applications folder. It runs natively on Apple silicon and Intel Macs.

The app is open source and signed ad hoc, but not notarised by Apple, so the first time macOS blocks it:

1. Open the app once and close the warning.
2. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to
   "A Nice Markdown was blocked".
3. Confirm with **Open**. From then on it opens normally.

Alternatively, run `xattr -dr com.apple.quarantine "/Applications/A Nice Markdown.app"` in Terminal.

### Or build it from source

The app is a Swift package with no third-party dependencies:

```bash
git clone https://github.com/critrip/a-nice-markdown.git
cd a-nice-markdown
./build.sh
```

This creates a universal (Apple silicon and Intel) `A Nice Markdown.app` in the project folder.
You can also double-click `Build.command` in Finder.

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

## Languages

The interface follows your macOS language and can be changed from **View → Language**:
English, Italiano, Español, Français, Deutsch, Português (Brasil), Русский and 中文 (简体).

Translations are plain gettext `.po` files in [`Languages/`](Languages), editable with Poedit or any PO tool.
You can add a new language or fix an existing one without rebuilding the app: put the `.po` file in
**View → Language → Open Languages Folder…** and choose **Reload Languages**.
See [TRANSLATING.md](TRANSLATING.md) to contribute.

## Supported formats

A Nice Markdown accepts every extension [anydoc](https://github.com/firecrawl/anydoc) recognises. anydoc detects the real format from the file's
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

[anydoc](https://github.com/firecrawl/anydoc) reads the text layer of a PDF. A scanned PDF is made of images and has no text, so anydoc rejects it.
Choose how the app handles those pages, at the bottom of the window or in Settings:

| OCR mode | What happens | Data leaves your Mac? |
|---|---|---|
| **Off** | Scanned PDFs are marked as errors. | No |
| **On this Mac** (default) | Apple's Vision framework reads the text locally, in the interface and macOS languages. | No |
| **Firecrawl** | `anydoc --ocr hosted` sends the whole PDF to [Firecrawl Parse](https://firecrawl.dev/parse). | **Yes** |

For Firecrawl, Settings let you choose the parse mode (`auto`, `fast`, `ocr`), add an optional API key
(stored in the macOS Keychain, passed to anydoc through the environment) and point to a self-hosted Firecrawl
server. Without a key, Firecrawl works with rate limits; see
[Firecrawl's rate limits](https://docs.firecrawl.dev/rate-limits).

The first local OCR on a Mac can take a minute while macOS loads its text-recognition model; after that it
takes about a second per page.

## Privacy

- Conversions run **locally** with [anydoc](https://github.com/firecrawl/anydoc). Local OCR runs locally with Apple Vision.
- The only network access happens when **you** ask for it: downloading a document from a link, or choosing
  **Firecrawl** as OCR mode.
- **Firecrawl is never remembered**: every time the app starts, OCR is back to *Off* or *On this Mac*.
- The app has no analytics, no telemetry and no accounts.

## Roadmap

- [x] macOS app (Apple silicon and Intel)
- [x] Downloadable macOS release
- [x] Community translations with `.po` files
- [ ] Notarised macOS release
- [ ] More conversion engines alongside anydoc
- [ ] Windows version
- [ ] Linux version

Platform-specific code lives in `Sources/ANiceMarkdown/Platform/`, separate from the conversion logic,
to make the ports easier.

## Project layout

```
Sources/ANiceMarkdown/
  Core/       queue, jobs, anydoc CLI, .po localization
  Platform/   AppKit, Keychain, clipboard, appearance, local OCR (Vision)
  UI/         SwiftUI views and styles
Languages/    translations (.pot template and .po files)
Resources/    app icon
scripts/      update-translations.py
build.sh      universal release build and .app packaging
```

## Relationship with anydoc and Firecrawl

A Nice Markdown is an **independent, unofficial** project. It is **not affiliated with, endorsed by or
sponsored by Firecrawl**. "Firecrawl" and "anydoc" are names of their respective owners and are used here only
to describe what this app works with.

- [**anydoc**](https://github.com/firecrawl/anydoc) is developed by [Firecrawl](https://github.com/firecrawl).
- **anydoc is not included** in this repository or in the app. You install it yourself from npm, and the app
  runs the `anydoc` command on your Mac.
- anydoc is released by Firecrawl under the [MIT License](https://github.com/firecrawl/anydoc/blob/main/LICENSE).
  Its license applies to anydoc; this repository's license applies to A Nice Markdown.
- **Firecrawl Parse** is an online service. If you use it through the Firecrawl OCR mode, Firecrawl's own terms
  and privacy policy apply.

## License

A Nice Markdown is released under the [MIT License](LICENSE).

Copyright © 2026 @CriTrip.
