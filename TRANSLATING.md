# Translating AnyDoc Nice Gui

AnyDoc Nice Gui uses standard [gettext](https://www.gnu.org/software/gettext/) `.po` files, so you can translate it
with any PO editor ([Poedit](https://poedit.net) is free) or a plain text editor. No programming needed.

## Files

| File | What it is |
|---|---|
| `Languages/messages.pot` | The template: every English string of the interface, with no translation. |
| `Languages/<code>.po` | One file per language, e.g. `it_IT.po`, `fr_FR.po`, `pt_BR.po`, `zh_CN.po`. |

Files are named with the `language_COUNTRY` convention: a two-letter [ISO 639](https://en.wikipedia.org/wiki/List_of_ISO_639_language_codes)
language code, an underscore and a two-letter [ISO 3166](https://en.wikipedia.org/wiki/ISO_3166-1_alpha-2) country code.
The menu shows each language by its own name (Deutsch, Français, 中文…); the country appears only when two files share
a language, such as `pt_BR` and `pt_PT`.

English is the source language and needs no file.

## Available languages

English, Italiano (`it_IT`), Español (`es_ES`), Français (`fr_FR`), Deutsch (`de_DE`), Português (`pt_BR`),
Русский (`ru_RU`), 中文 (`zh_CN`).

The non-Italian translations are a first version: corrections from native speakers are very welcome.

## Try a translation without building the app

1. In AnyDoc Nice Gui choose **View → Language → Open Languages Folder…**. It opens
   `~/Library/Application Support/AnyDoc Nice Gui/Languages/`.
2. Copy `Languages/messages.pot` there and rename it, for example `ja_JP.po`
   (or copy an existing `.po` to improve it: a file in this folder wins over the one built into the app).
3. Translate it with Poedit and save.
4. Choose **View → Language → Reload Languages**, then pick your language from the same menu.

Missing translations simply show in English, so you can test a partial file at any time.

## Rules for translators

- **Keep placeholders** exactly as they are: `%d` is a number, `%@` is a text (a file name, an error, a version).
  If a translation has different placeholders, the app ignores it and shows the English text.
  To change their order, use positions: `%2$d … %1$d`.
- Keep keyboard symbols (`⌘O`, `⇧⌘V`), file extensions and product names (anydoc, Firecrawl, Markdown, macOS) unchanged.
- Keep it short: buttons and menu items have limited space.
- Lines marked *fuzzy* in Poedit are ignored by the app until you confirm them.

## Send your translation

Open a pull request that adds or changes the file in `Languages/`. If you are not familiar with Git, open an
[issue](https://github.com/critrip/anydoc-nice-gui/issues) and attach the `.po` file.

## For developers

Every visible string is written in English in the code with `L("…")`, or `L("Convert %d", count)` with placeholders.
After adding or changing strings, run:

```bash
python3 scripts/update-translations.py
```

It regenerates `messages.pot` from the sources and updates every `.po`: new strings are added empty, existing
translations are kept, unused ones are removed. `./build.sh` copies `Languages/*.po` into the app.
