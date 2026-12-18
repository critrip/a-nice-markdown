#!/usr/bin/env python3
"""Extracts interface strings from the Swift sources and updates the translation catalogs.

    python3 scripts/update-translations.py

- Every string passed to L("...") in Sources/ is written to Languages/messages.pot (the template).
- Every Languages/*.po file is updated: new strings are added with an empty translation,
  existing translations are kept, strings no longer used are removed.

Only the Python standard library is needed. Poedit, Weblate and gettext's msgmerge work on the same files.
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = os.path.join(ROOT, "Sources")
LANGUAGES = os.path.join(ROOT, "Languages")
CALL = re.compile(r'\bL\(\s*"((?:[^"\\]|\\.)*)"')


def swift_unescape(s):
    return re.sub(r'\\(.)', lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def po_quote(s):
    s = s.replace("\\", "\\\\").replace('"', '\\"').replace("\t", "\\t")
    if "\n" not in s:
        return '"%s"' % s
    parts = s.split("\n")
    lines = ['""'] + ['"%s\\n"' % p for p in parts[:-1]]
    if parts[-1]:
        lines.append('"%s"' % parts[-1])
    return "\n".join(lines)


def extract():
    found = {}  # msgid -> [references]
    for dirpath, _, files in sorted(os.walk(SOURCES)):
        for name in sorted(files):
            if not name.endswith(".swift"):
                continue
            path = os.path.join(dirpath, name)
            rel = os.path.relpath(path, ROOT)
            with open(path, encoding="utf-8") as f:
                for number, line in enumerate(f, 1):
                    for m in CALL.finditer(line):
                        found.setdefault(swift_unescape(m.group(1)), []).append("%s:%d" % (rel, number))
    return found


def parse_po(path):
    entries, header = {}, ""
    msgid = msgstr = None
    field = None
    fuzzy = next_fuzzy = False

    def unquote(s):
        s = s.strip()[1:-1]
        return re.sub(r'\\(.)', lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)

    def flush():
        nonlocal msgid, msgstr, header
        if msgid is not None:
            if msgid == "":
                header = msgstr or ""
            else:
                entries[msgid] = (msgstr or "", fuzzy)
        msgid = msgstr = None

    with open(path, encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line:
                flush(); field = None; continue
            if line.startswith("#,"):
                next_fuzzy = "fuzzy" in line; continue
            if line.startswith("#"):
                continue
            if line.startswith("msgid "):
                flush(); fuzzy, next_fuzzy = next_fuzzy, False
                msgid = unquote(line[6:]); field = "id"
            elif line.startswith("msgstr "):
                msgstr = unquote(line[7:]); field = "str"
            elif line.startswith('"'):
                if field == "id": msgid += unquote(line)
                elif field == "str": msgstr += unquote(line)
    flush()
    return header, entries


def write(path, header, strings, translations):
    out = ['msgid ""', "msgstr " + po_quote(header), ""]
    for msgid, refs in strings.items():
        out += ["#: " + " ".join(refs)]
        if "%" in msgid:
            out += ["#, c-format"]
        text, fuzzy = translations.get(msgid, ("", False))
        if fuzzy:
            out[-1] = out[-1] + ", fuzzy" if out[-1].startswith("#,") else out[-1]
            if not out[-1].startswith("#,"):
                out += ["#, fuzzy"]
        out += ["msgid " + po_quote(msgid), "msgstr " + po_quote(text), ""]
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out))


TEMPLATE_HEADER = (
    "Project-Id-Version: A Nice Markdown\n"
    "Report-Msgid-Bugs-To: https://github.com/critrip/a-nice-markdown/issues\n"
    "MIME-Version: 1.0\n"
    "Content-Type: text/plain; charset=UTF-8\n"
    "Content-Transfer-Encoding: 8bit\n"
)


def main():
    strings = extract()
    os.makedirs(LANGUAGES, exist_ok=True)
    write(os.path.join(LANGUAGES, "messages.pot"), TEMPLATE_HEADER, strings, {})
    print("messages.pot: %d strings" % len(strings))
    for name in sorted(os.listdir(LANGUAGES)):
        if not name.endswith(".po"):
            continue
        path = os.path.join(LANGUAGES, name)
        header, entries = parse_po(path)
        write(path, header, strings, entries)
        done = sum(1 for k in strings if entries.get(k, ("", False))[0] and not entries[k][1])
        missing = [k for k in strings if not entries.get(k, ("", False))[0]]
        print("%s: %d/%d translated" % (name, done, len(strings)))
        if "--verbose" in sys.argv:
            for k in missing:
                print("   missing: %r" % k)


if __name__ == "__main__":
    main()
