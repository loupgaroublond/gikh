#!/usr/bin/env python3
"""Write Resources/Keywords.txt: the Yiddish keyword words, one per line, sorted by code point.

Sources (run from anywhere; paths are relative to this script, which lives in Examples/viewer/tools/):
  1. every `keyword: true` entry of lexicon/canonical.yaml and lexicon/suggested.yaml
     (canonical wins when both tiers have the same English keyword), and
  2. every row of Sources/GikhCore/Generated/CompiledKeywordTable.swift, the generated
     dictionary 1, which also holds the compound and `#` keywords (`willSet`, `Self`, `#if`).
The lexicon files are a flat list of entries; a tiny line parser is enough (no PyYAML here).
Run with:  python3 -I Examples/viewer/tools/make-keywords.py            (writes Resources/Keywords.txt)
           python3 -I Examples/viewer/tools/make-keywords.py --stdout   (prints the file, writes nothing)
           python3 -I Examples/viewer/tools/make-keywords.py --check    (exit 0 if Resources/Keywords.txt is
                                                                         current, 1 if not; writes nothing)
W09e.6 runs --check and compares --stdout with the committed file byte for byte (D-0099).
"""
import pathlib
import re
import sys

here = pathlib.Path(__file__).resolve().parent
repo = here.parent.parent.parent
words = {}  # english -> yiddish

def entries(path):
    current = None
    for line in path.read_text(encoding="utf-8").splitlines():
        match = re.match(r"^  - yiddish: (.*)$", line)
        if match:
            if current:
                yield current
            current = {"yiddish": match.group(1).strip().strip('"')}
            continue
        match = re.match(r"^    (english|keyword): (.*)$", line)
        if match and current is not None:
            current[match.group(1)] = match.group(2).strip().strip('"')
    if current:
        yield current

for tier in ("canonical", "suggested"):
    for entry in entries(repo / "lexicon" / f"{tier}.yaml"):
        if entry.get("keyword") == "true":
            words.setdefault(entry["english"], entry["yiddish"])

table = (repo / "Sources/GikhCore/Generated/CompiledKeywordTable.swift").read_text(encoding="utf-8")
for english, escaped in re.findall(r'KeywordRow\(english: "([^"]+)", yiddish: "([^"]+)"', table):
    yiddish = re.sub(r"\\u\{([0-9A-F]+)\}", lambda m: chr(int(m.group(1), 16)), escaped)
    if english in words and words[english] != yiddish:
        print(f"note: {english}: lexicon {words[english]!r} vs compiled table {yiddish!r}; both kept", file=sys.stderr)
        words[english + " (table)"] = yiddish
    else:
        words[english] = yiddish

lines = sorted(set(words.values()))
text = "\n".join(lines) + "\n"
target = here.parent / "Resources" / "Keywords.txt"
mode = sys.argv[1] if len(sys.argv) > 1 else ""
if mode == "--stdout":
    sys.stdout.write(text)
elif mode == "--check":
    current = target.read_text(encoding="utf-8") if target.is_file() else None
    if current == text:
        print(f"Resources/Keywords.txt is current ({len(lines)} keyword words)")
    else:
        print("Resources/Keywords.txt is not current: run python3 -I Examples/viewer/tools/make-keywords.py")
        sys.exit(1)
elif mode == "":
    target.write_text(text, encoding="utf-8")
    print(f"wrote {len(lines)} keyword words to Examples/viewer/Resources/Keywords.txt")
else:
    sys.exit("usage: make-keywords.py [--stdout | --check]")
