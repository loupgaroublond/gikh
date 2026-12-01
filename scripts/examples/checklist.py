# W09x.1 (docs/w09-test-plan.md §2.2): the checklist covers every area the design lists for the
# name: W09x.1: CHECKLIST.md covers every design area and its locations hold the names they cite
# app, at real locations.
#
#   python3 -I checklist.py <app> <Examples/<app>> <regenerated Mode A Sources dir>
#
# - CHECKLIST.md has a table; every row cites at least one location; every area the design lists
#   (AREAS below, matched on the first cell) has a row.
# - A location is `<Stem>.gikh:N`, `:N-M`, `:N,M` (en dash too); a bare `:N` continues the last
#   file named in the same row. `project.yml:N` is allowed (the viewer's document type). A location
#   written `.swift` or with a `Sources/` prefix is refused. The file must exist under
#   Examples/<app>/Sources (or Harness/ for the viewer) with at least N (and M) lines.
# - The name is really there: for every backticked span of a row that starts with a name, its key
#   name (the last component of the leading dotted name, after any @ # . \) must be a word token on
#   one of the row's cited lines of the regenerated Mode A (project.yml: of that file's text).
# Prints one line per area and location; the last line says why it fails.
import os, re, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize

app, ex, mode_a = sys.argv[1:4]

AREAS = {
    "cli": [("Foundation", r"\bFoundation\b"), ("ArgumentParser", r"ArgumentParser"),
            ("file I/O", r"\bfile I/?O\b"), ("networking", r"\bnetwork"),
            ("string processing", r"\bstring processing\b")],
    "swiftui": [("views", r"\bviews?\b"), ("state", r"\bstate\b"), ("navigation", r"\bnavigation\b"),
                ("modifiers", r"\bmodifiers?\b"), ("shapes", r"\bshapes?\b"), ("colors", r"\bcolou?rs?\b"),
                ("gestures", r"\bgestures?\b"), ("animations", r"\banimations?\b")],
    "charts": [("Swift Charts: Chart", r"`Chart[`(]"), ("BarMark", r"`BarMark`"), ("LineMark", r"`LineMark`"),
               ("PointMark", r"`PointMark`"), ("AreaMark", r"`AreaMark`"), ("RuleMark", r"`RuleMark`"),
               ("SectorMark", r"`SectorMark`"), ("RectangleMark", r"`RectangleMark`")],
    "swiftdata": [("@Model", r"`@Model`"), ("ModelContainer", r"`ModelContainer"), ("FetchDescriptor", r"`FetchDescriptor`"),
                  ("queries", r"`@Query`|\bquer(y|ies)\b")],
    "viewer": [("DocumentGroup", r"DocumentGroup"), ("opening .gikh files", r"document type|FileDocument|\bopen"),
               ("syntax highlighting", r"syntax highlighting"), ("RTL rendering", r"\bRTL\b"),
               ("file-tree sidebar", r"file.tree"), ("several files tiled in one window", r"\btil(ing|ed|e)\b")],
}

problems = []
def problem(msg):
    problems.append(msg)
    print("PROBLEM: " + msg)

path = os.path.join(ex, "CHECKLIST.md")
if not os.path.isfile(path):
    print("Examples/%s/CHECKLIST.md does not exist" % app)
    sys.exit(1)

def split_cells(line):
    cells, cur, tick = [], "", False
    for ch in line.strip().strip("|"):
        if ch == "`":
            tick = not tick
        if ch == "|" and not tick:
            cells.append(cur)
            cur = ""
        else:
            cur += ch
    cells.append(cur)
    return [c.strip() for c in cells]

rows = []
for n, line in enumerate(open(path, encoding="utf-8"), 1):
    if not line.lstrip().startswith("|"):
        continue
    cells = split_cells(line)
    if all(re.fullmatch(r":?-{3,}:?", c) for c in cells if c):
        continue
    rows.append((n, cells))
if len(rows) < 2:
    print("Examples/%s/CHECKLIST.md has no table rows" % app)
    sys.exit(1)
rows = rows[1:]  # the header

source_dirs = [os.path.join(ex, "Sources")] + ([os.path.join(ex, "Harness")] if app == "viewer" else [])
def find_gikh(stem):
    for d in source_dirs:
        for dp, _dn, fn in os.walk(d):
            if stem + ".gikh" in fn:
                return os.path.join(dp, stem + ".gikh")
    return None

def lines_of(p):
    return open(p, encoding="utf-8", newline="").read().split("\n")

LOC = re.compile(r"(?P<file>(?:[\w./\-]|[^\x00-\x7f])*?\.(?:gikh|swift|yml))?:(?P<spec>\d+(?:\s*[-–]\s*\d+)?(?:,\d+(?:\s*[-–]\s*\d+)?)*)")
NAME = re.compile(r"^[@#.\\]*([A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*)")
def extend(toks, nums):
    """The cited lines, each extended over the statement it starts: a line holding only attributes
    covers the declaration below it, and a ( or [ left open at the end of a line covers the lines
    up to its closing bracket. Braces never extend (a cited `struct X {` is not its whole body)."""
    by_line = {}
    for t in toks:
        if t.kind not in ("ws", "nl", "marker", "line_comment", "block_comment"):
            by_line.setdefault(t.line, []).append(t)
    last_line = max(by_line) if by_line else 0
    out = set()
    for n in nums:
        k = n
        out.add(k)
        while True:
            line_toks = by_line.get(k, [])
            attributes_only = bool(line_toks) and line_toks[0].text == "@" and all(
                t.kind in ("word", "punct", "str_open", "str_text", "str_close", "number", "op") for t in line_toks)
            depth = 0
            for t in line_toks:
                if t.kind == "punct" and t.text in "([":
                    depth += 1
                elif t.kind == "punct" and t.text in ")]":
                    depth -= 1
            if (attributes_only and not any(t.text in ("var", "let", "func", "class", "struct", "enum", "init") for t in line_toks)) or depth > 0:
                # continue to the next line; for brackets, until they close
                open_depth = depth
                k += 1
                while k <= last_line and k not in by_line:
                    k += 1
                if k > last_line:
                    break
                out.add(k)
                if open_depth > 0:
                    while k <= last_line:
                        for t in by_line.get(k, []):
                            if t.kind == "punct" and t.text in "([":
                                open_depth += 1
                            elif t.kind == "punct" and t.text in ")]":
                                open_depth -= 1
                        out.add(k)
                        if open_depth <= 0:
                            break
                        k += 1
                    break
                continue
            break
    return out

def is_api_name(span):
    """Spans that name files, extensions, UTIs or command-line text are not API names."""
    if "/" in span or " " in span.strip():
        return bool(re.match(r"^[@#.\\]*[A-Za-z_]\w*(\.\w+)*\(", span))  # a call with spaces in its arguments
    if re.search(r"\.(py|txt|json|html|yml|plist|md|gikh|swift|sh)$", span):
        return False
    if re.fullmatch(r"[a-z]+(\.[a-z][\w-]*)+", span) and ("-" in span or span.count(".") >= 2):
        return False  # org.gikh.source, public.plain-text
    if span.startswith("-"):
        return False
    return True

cited_total = checked_names = 0
for n, cells in rows:
    area, text = cells[0], " | ".join(cells)
    locations, last = [], None
    for m in LOC.finditer(text):
        f = m.group("file")
        if f:
            if f.endswith(".swift"):
                problem("CHECKLIST.md line %d: location '%s' is still written .swift" % (n, m.group(0)))
                continue
            if f.startswith("Sources/") or "/" in f:
                problem("CHECKLIST.md line %d: location '%s' must be '<Stem>.gikh:N' without a folder" % (n, m.group(0)))
                continue
            last = f
        elif last is None:
            problem("CHECKLIST.md line %d: location '%s' names no file and follows none" % (n, m.group(0)))
            continue
        numbers = []
        for part in m.group("spec").split(","):
            ends = [int(x) for x in re.split(r"\s*[-–]\s*", part.strip())]
            numbers.append((ends[0], ends[-1]))
        locations.append((last, numbers))
    if not locations:
        problem("CHECKLIST.md line %d: the row '%s' cites no location" % (n, area[:60]))
        continue
    cited_lines = {}  # file -> set of line numbers (Mode A text lines)
    for f, numbers in locations:
        if f == "project.yml":
            p = os.path.join(ex, "project.yml")
        elif f.endswith(".gikh"):
            p = find_gikh(f[:-5])
        else:
            problem("CHECKLIST.md line %d: '%s' is neither a .gikh file nor project.yml" % (n, f))
            continue
        if not p or not os.path.isfile(p):
            problem("CHECKLIST.md line %d: %s does not exist under Examples/%s/%s" % (n, f, app, "Sources or Harness" if app == "viewer" else "Sources"))
            continue
        count = len(lines_of(p))
        for lo, hi in numbers:
            if hi < lo or hi > count or lo < 1:
                problem("CHECKLIST.md line %d: %s:%d-%d is outside the file (%d lines)" % (n, f, lo, hi, count))
                continue
            cited_lines.setdefault(f, set()).update(range(lo, hi + 1))
            cited_total += 1
            print("location OK: %s %s:%d%s" % (area[:40], f, lo, "-%d" % hi if hi != lo else ""))
    # The name is really there.
    words = set()
    for f, nums in cited_lines.items():
        if f == "project.yml":
            text_lines = lines_of(os.path.join(ex, "project.yml"))
            for k in nums:
                words.update(re.findall(r"[A-Za-z_][A-Za-z0-9_.-]*", text_lines[k - 1]))
                words.update(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", text_lines[k - 1]))
            continue
        mp = None
        for dp, _dn, fn in os.walk(mode_a):
            if f[:-5] + ".swift" in fn:
                mp = os.path.join(dp, f[:-5] + ".swift")
        if not mp:
            problem("CHECKLIST.md line %d: the regenerated Mode A has no %s.swift" % (n, f[:-5]))
            continue
        toks = tokenize(open(mp, encoding="utf-8", newline="").read(), "swift")
        for t in toks:
            if t.line in extend(toks, nums):
                if t.kind in ("word", "pound"):
                    words.add(t.text.lstrip("#").strip("`"))
                elif t.kind == "str_text":
                    words.update(re.findall(r"[A-Za-z_][A-Za-z0-9_]*", t.text))
    for span in re.findall(r"`([^`]+)`", text):
        if re.search(r"\.(gikh|swift|yml):\d", span):
            continue
        m = NAME.match(span)
        if not m or not is_api_name(span):
            continue
        key = m.group(1).split(".")[-1]
        checked_names += 1
        if key not in words:
            problem("CHECKLIST.md line %d: `%s` (name %s) is on none of the row's cited lines in the regenerated Mode A (%s)"
                    % (n, span, key, ", ".join("%s:%s" % (f, ",".join(str(x) for x in sorted(v))) for f, v in sorted(cited_lines.items()))))

for label, rx in AREAS[app]:
    hits = [n for n, cells in rows if re.search(rx, cells[0], re.IGNORECASE)]
    if hits:
        print("area OK: %s (CHECKLIST.md line %s)" % (label, ", ".join(str(h) for h in hits)))
    else:
        problem("the area '%s' of the design has no row in CHECKLIST.md" % label)

print("%d rows, %d locations, %d names checked against their lines" % (len(rows), cited_total, checked_names))
if problems:
    print("%d problems in Examples/%s/CHECKLIST.md; first: %s" % (len(problems), app, problems[0]))
    sys.exit(1)
print("Examples/%s/CHECKLIST.md: every area of the design is present, every location exists and holds the name it cites" % app)
