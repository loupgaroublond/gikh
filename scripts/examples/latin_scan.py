# W09x.5's English scan (docs/w09-test-plan.md §2.2, Q4; D-0070 item 5): an independent tokenizer
# name: W09x.5: the independent scan for Latin letters in the code and comments of .gikh files
# (swifttok.py), not GikhCore's.
#
#   python3 -I latin_scan.py <keyword-table.swift or -> <file.gikh>...
#
# Scanned: every code token (words, keywords, attribute names, `#` names, labels, and every token
# inside a `/(…)` interpolation) and the text of comments. A hit is any letter of the Unicode
# script Latin (fullwidth and accented letters too). Not scanned: string literal text, the words
# `MARK:` and `TODO:` at the start of a comment (those words only), numeric literals, extended regex
# literals, and the platform names in the arguments of @available, #available, #unavailable and
# @backDeployed (D-0070 item 3, 5), whose Yiddish spellings are read from the compiled keyword table
# when one is given. Bidi markers are separators, never letters: the tokenizer splits at them first.
# Prints every hit as `<file>:<line>:<column>: <token>` (column in Unicode scalars; a hit in a comment
# ends in ` (comment)`), then the total.
# Exit 1 when there is a hit.
import os, re, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize, is_latin_letter

PLATFORMS = {"macOS", "iOS", "tvOS", "watchOS", "visionOS", "macCatalyst", "OSX", "iOSApplicationExtension",
             "macOSApplicationExtension", "macCatalystApplicationExtension", "tvOSApplicationExtension",
             "watchOSApplicationExtension", "visionOSApplicationExtension", "swift", "_PackageDescription", "Linux",
             "Windows", "Android", "OpenBSD", "FreeBSD", "WASI", "DriverKit"}
AVAILABILITY = {"available", "unavailable", "backDeployed"}

def availability_words(table_path):
    """The Mode B spellings (English and Yiddish) of the availability attribute and conditions."""
    words = set(AVAILABILITY)
    if table_path and table_path != "-":
        text = open(table_path, encoding="utf-8").read()
        for eng, yid in re.findall(r'english: "([^"]*)", yiddish: "([^"]*)"', text):
            if eng.lstrip("#@") in AVAILABILITY:
                words.add(re.sub(r"\\u\{([0-9A-Fa-f]+)\}", lambda m: chr(int(m.group(1), 16)), yid).lstrip("#@"))
    return words

def scan(path, avail):
    text = open(path, encoding="utf-8", newline="").read()
    toks = tokenize(text, "B")
    hits = []
    exempt_depth = None  # paren depth inside an availability argument list
    depth = 0
    prev = []
    for t in toks:
        if t.kind == "punct" and t.text == "(":
            depth += 1
            if exempt_depth is None and len(prev) >= 1 and prev[-1].kind in ("word", "pound") and \
                    prev[-1].text.lstrip("#") in avail and (prev[-1].kind == "pound" or (len(prev) >= 2 and prev[-2].text == "@")):
                exempt_depth = depth
        elif t.kind == "punct" and t.text == ")":
            if exempt_depth == depth:
                exempt_depth = None
            depth -= 1
        if t.kind in ("word", "pound", "attr"):
            word = t.text
            if exempt_depth is not None and word in PLATFORMS:
                pass
            elif any(is_latin_letter(c) for c in word):
                hits.append((t.line, t.col, word, ""))
        elif t.kind in ("line_comment", "block_comment"):
            body = t.text
            start = 2  # after // or /*
            while start < len(body) and body[start] in "/*! \t\u200f\u2067\u2066\u2068\u2069":
                start += 1
            for tag in ("MARK:", "TODO:"):
                if body.startswith(tag, start):
                    start += len(tag)
                    break
            line, col = t.line, t.col
            for i, c in enumerate(body):
                if c == "\n":
                    line, col = line + 1, 1
                    continue
                if i >= start and is_latin_letter(c):
                    m = re.match(r"\w+", body[i:])
                    word = m.group(0) if m else c
                    if not (i > start and is_latin_letter(body[i - 1])):
                        hits.append((line, col, word, " (comment)"))
                col += 1
        if t.kind not in ("ws", "nl", "marker"):
            prev.append(t)
            prev = prev[-3:]
    return hits

def main():
    table = sys.argv[1]
    avail = availability_words(table)
    total = 0
    for path in sys.argv[2:]:
        for line, col, word, where in scan(path, avail):
            print("%s:%d:%d: %s%s" % (path, line, col, word, where))
            total += 1
    print("%d Latin-letter tokens in %d files" % (total, len(sys.argv) - 2))
    sys.exit(1 if total else 0)

if __name__ == "__main__":
    main()
