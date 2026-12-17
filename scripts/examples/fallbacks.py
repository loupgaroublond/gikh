# W09x.10 (docs/w09-test-plan.md §2.2, Q20): the English fallbacks of an app's Mode C, by kind.
# name: W09x.10: the fallback report's classes, tasks and counts, nothing hidden, PROGRESS.md's table
#
#   python3 -I fallbacks.py <app> <report.tsv> <Mode C dir> <keyword-table.swift> <tasks dir> <PROGRESS.md> <out dir>
#
# 1. The report (`gikh to-hybrid … --fallback-report`, P12): one row per English fallback token,
#    `file⟶line⟶column⟶class⟶task⟶english⟶yiddish` (tab-separated; a header row starting `file` is
#    allowed). Every class is known; every task id names tasks/<id>-*.md with kind = "fallback".
# 2. Counted per class: occurrences and distinct English names. `untranslated` must be 0.
# 3. Nothing hidden: an independent tokenizer (swifttok.py) lists every Mode C token holding a Latin
#    letter, leaving out the English side of the compiled keyword table, string text, comments,
#    `#sourceLocation` lines, regex and numeric literals, `_`, module names on import lines and
#    _GikhImplicitImports.swift. That list must equal the report's rows: the same multiset of
#    (file stem, line, English token), line counted as in the .gikh file (Mode C line minus its
#    one-line #sourceLocation header). A Latin token without a report row is a hidden English name.
#    A word of the keyword table is still counted (task 0148, D-0140) where it stands as a name:
#    after `.` (except `self`, `Type`, `Protocol`, `init`), and as an argument label: in a call
#    or subscript (`(for: …)`, `[keyPath: …]`), in a declaration before the parameter's own name
#    (`(in bounds: …)`) and inside a compound name (`f(a:in:for:)`). `self`, `Self`, `nil`,
#    `true`, `false` and `super` are never taken for a label.
#    Still missed: a keyword-table word as the label of a trailing closure (`} in: { … }`).
#    Known false failures, all loud (the check fails, nothing is hidden): `[try x: 1]`,
#    `[await x: 2]` and the type `[any P: Int]` count `try`, `await` and `any` as labels.
# 4. PROGRESS.md holds, between <!-- W09-fallbacks:begin --> and <!-- W09-fallbacks:end -->, a
#    table with a header row `| App | <class> | … |` and one row per app whose cells are
#    `occurrences/distinct`; the app's row must equal what this run computed.
# Writes fallbacks.tsv and fallbacks-summary.txt into <out dir>. Last line says why it fails.
import collections, glob, os, re, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize, is_latin_letter

app, report, modec, table, tasks_dir, progress, out = sys.argv[1:8]
CLASSES = ["requirement", "override", "enum-case-pattern", "variadic", "untranslated", "unsupported", "macro",
           "macro-argument", "selector", "implicit-name", "builtin-label", "tuple-label", "attribute", "key-path",
           "model-name"]
# D-0179/D-0183 (task 0214): `model-name` rows are SwiftData's model names, which Core Data needs in ASCII. They are a
# spelling the framework forces (as D-0022's module names), not words waiting for a translation: their task must exist
# but need not be of kind "fallback".
FORCED = {"model-name": "0214"}
problems = []
def problem(msg):
    problems.append(msg)
    print("PROBLEM: " + msg)

rows = []
for n, line in enumerate(open(report, encoding="utf-8"), 1):
    line = line.rstrip("\n")
    if not line or (n == 1 and line.startswith("file\t")):
        continue
    f = line.split("\t")
    if len(f) != 7 or not f[1].isdigit() or not f[2].isdigit():
        problem("report line %d is not file⟶line⟶column⟶class⟶task⟶english⟶yiddish: %r" % (n, line[:120])); continue
    rows.append({"file": f[0], "line": int(f[1]), "col": int(f[2]), "class": f[3], "task": f[4], "english": f[5], "yiddish": f[6]})

task_kinds = {}
for p in glob.glob(os.path.join(tasks_dir, "*.md")):
    m = re.match(r"(\d{4})-", os.path.basename(p))
    if m:
        k = re.search(r'^kind = "([^"]*)"', open(p, encoding="utf-8").read(), re.M)
        task_kinds[m.group(1)] = k.group(1) if k else None
for r in rows:
    if r["class"] not in CLASSES:
        problem("unknown fallback class %r (%s:%d)" % (r["class"], r["file"], r["line"]))
    tid = r["task"].lstrip("#")
    if tid not in task_kinds:
        problem("class %s: task %r has no file tasks/%s-*.md" % (r["class"], r["task"], tid))
    elif r["class"] in FORCED:
        if tid != FORCED[r["class"]]:
            problem("class %s: task %s, not %s (%s:%d)" % (r["class"], tid, FORCED[r["class"]], r["file"], r["line"]))
    elif task_kinds[tid] != "fallback":
        problem("task %s (class %s) has kind = %r, not \"fallback\"" % (tid, r["class"], task_kinds[tid]))

# 2. counts
occ = collections.Counter(r["class"] for r in rows)
names = collections.defaultdict(set)
for r in rows:
    names[r["class"]].add(r["english"])
summary = ["%s\t%d/%d" % (c, occ[c], len(names[c])) for c in CLASSES]
if occ["untranslated"]:
    problem("%d untranslated fallbacks (they would also fail W09x.5)" % occ["untranslated"])

# 3. hidden English
keywords = set(re.findall(r'english: "([^"]*)"', open(table, encoding="utf-8").read()))
keywords |= {k.lstrip("#@") for k in keywords}
if len(keywords) < 50:
    problem("the keyword table read from the tool has only %d English keywords" % len(keywords))
found = []
modec_files = [p for p in sorted(glob.glob(os.path.join(modec, "**", "*.swift"), recursive=True))
               if os.path.basename(p) != "_GikhImplicitImports.swift"]
if not modec_files:   # review S2: nothing to count is not "no fallback"
    problem("the Mode C directory %s holds no .swift file" % modec)
# D-0183: a model-name row is a model's ASCII name (the alias's target), a forwarded stored property, or `newValue`.
modec_text = "".join(open(p, encoding="utf-8").read() for p in modec_files)
forced_names = set(re.findall(r"typealias \S+ = ([A-Za-z_][A-Za-z0-9_]*)", modec_text))
forced_names |= set(re.findall(r"\{ get \{ ([A-Za-z_][A-Za-z0-9_]*) \} set \{", modec_text)) | {"newValue"}
for r in rows:
    if r["class"] in FORCED and r["english"] not in forced_names:
        problem("class %s: %r (%s:%d) is not a model or a forwarded property in Mode C" % (r["class"], r["english"], r["file"], r["line"]))
for p in sorted(glob.glob(os.path.join(modec, "**", "*.swift"), recursive=True)):
    if os.path.basename(p) == "_GikhImplicitImports.swift":
        continue
    stem = os.path.splitext(os.path.basename(p))[0]
    text = open(p, encoding="utf-8", newline="").read()
    toks = tokenize(text, "swift")
    header = 1 if text.startswith("#sourceLocation(") else 0
    skip_lines = set()
    import_lines = set()
    for i, t in enumerate(toks):
        if t.kind == "pound" and t.text == "#sourceLocation":
            skip_lines.add(t.line)
        if t.kind == "word" and t.text == "import":
            import_lines.add(t.line)
    prev_sig = {}
    last = None
    for i, t in enumerate(toks):
        prev_sig[i] = last
        if t.kind not in ("ws", "nl", "marker", "line_comment", "block_comment"):
            last = t
    next_sig = {}
    last = None
    for i in range(len(toks) - 1, -1, -1):
        next_sig[i] = last
        if toks[i].kind not in ("ws", "nl", "marker", "line_comment", "block_comment"):
            last = i
    for i, t in enumerate(toks):
        if t.kind not in ("word", "pound"):
            continue
        if t.line in skip_lines or t.text == "_":
            continue
        word = t.text.strip("`").lstrip("#")
        if not any(is_latin_letter(c) for c in word):
            continue
        # A keyword's English is skipped, but never after `.` (review S1): `.open(…)`, `.none`, `.set`
        # are member names, not keywords, except these four.
        after_dot = prev_sig[i] is not None and prev_sig[i].text == "."
        # Nor where it stands as an argument label (task 0148, D-0140): in a call `(for: …)`,
        # `[keyPath: …]`, or in a declaration before the parameter's own name, `(in bounds: …)`.
        # A keyword that can be a value (`[self: 1]`) is left out of that.
        n1 = next_sig[i]
        n2 = next_sig[n1] if n1 is not None else None
        as_label = (prev_sig[i] is not None and prev_sig[i].text in ("(", ",", "[")
                    and word not in ("self", "Self", "nil", "true", "false", "super")
                    and n1 is not None
                    and (toks[n1].text == ":"
                         or (toks[n1].kind == "word" and n2 is not None and toks[n2].text == ":")))
        # Or between two colons, inside a compound name: `f(a:in:for:)` (review of task 0148).
        as_label = as_label or (prev_sig[i] is not None and prev_sig[i].text == ":" and n1 is not None
                                and toks[n1].text == ":" and word not in ("self", "Self", "nil", "true", "false", "super"))
        if (t.text in keywords or word in keywords) and not as_label and (not after_dot or word in ("self", "Type", "Protocol", "init")):
            continue
        if t.line in import_lines:
            continue  # module names on import lines (and attributes such as @_exported on them)
        found.append((stem, t.line - header, word))
reported = collections.Counter((os.path.splitext(os.path.basename(r["file"]))[0], r["line"], r["english"]) for r in rows)
tokens = collections.Counter(found)
hidden = sorted((tokens - reported).elements())
phantom = sorted((reported - tokens).elements())
for h in hidden[:10]:
    print("hidden English (a Latin token without a report row): %s:%d: %s" % h)
for h in phantom[:10]:
    print("report row without a Latin token in Mode C: %s:%d: %s" % h)
if hidden:
    problem("%d Latin tokens in Mode C have no report row (hidden English names); first: %s:%d: %s" % ((len(hidden),) + hidden[0]))
if phantom:
    problem("%d report rows name no Latin token of Mode C; first: %s:%d: %s" % ((len(phantom),) + phantom[0]))

os.makedirs(out, exist_ok=True)
with open(os.path.join(out, "fallbacks.tsv"), "w", encoding="utf-8") as h:
    for r in rows:
        h.write("\t".join(str(r[k]) for k in ("file", "line", "col", "class", "task", "english", "yiddish")) + "\n")
with open(os.path.join(out, "fallbacks-summary.txt"), "w", encoding="utf-8") as h:
    h.write("%s: occurrences/distinct per class\n" % app + "\n".join(summary) + "\n")
print("%s: %d fallback tokens; per class (occurrences/distinct): %s" % (app, len(rows), ", ".join("%s %d/%d" % (c, occ[c], len(names[c])) for c in CLASSES if occ[c])))
print("independent tokenizer: %d Latin tokens in Mode C outside keywords, strings, comments, literals and imports" % len(found))

# 4. PROGRESS.md
text = open(progress, encoding="utf-8").read()
m = re.search(r"<!-- W09-fallbacks:begin -->\n(.*?)<!-- W09-fallbacks:end -->", text, re.S)
if not m:
    problem("PROGRESS.md has no <!-- W09-fallbacks:begin --> … <!-- W09-fallbacks:end --> table")
else:
    lines = [l for l in m.group(1).splitlines() if l.strip().startswith("|")]
    cells = lambda l: [c.strip() for c in l.strip().strip("|").split("|")]
    if not lines:
        problem("the W09-fallbacks table in PROGRESS.md is empty")
    else:
        head = cells(lines[0])
        missing = [c for c in CLASSES if c not in head]
        if head[0].lower() != "app" or missing:
            problem("the W09-fallbacks table's header must be | App | <class> | … | with every class; missing: %s" % missing)
        row = next((cells(l) for l in lines[2:] if cells(l)[0] == app), None)
        if row is None:
            problem("the W09-fallbacks table in PROGRESS.md has no row for %s" % app)
        elif not missing:
            for c in CLASSES:
                want = "%d/%d" % (occ[c], len(names[c]))
                i = head.index(c)
                got = row[i] if i < len(row) else ""
                if got != want:
                    problem("PROGRESS.md W09-fallbacks, %s, %s: %r, but this run counts %s" % (app, c, got, want))
if problems:
    print("W09x.10: %d problems; first: %s" % (len(problems), problems[0]))
    sys.exit(1)
print("%s: every fallback is reported with its class and task, nothing is hidden, and PROGRESS.md records %s" % (app, ", ".join(s.replace("\t", " ") for s in summary if not s.endswith("\t0/0")) or "no fallback"))
