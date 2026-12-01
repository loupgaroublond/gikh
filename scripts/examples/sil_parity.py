# W09x.11 and W09x.12 (docs/w09-test-plan.md §2.2, Q21): Mode C means what Mode A means.
# name: W09x.11/.12: Mode C resolves and witnesses as Mode A does, compared in canonical SIL
#
#   python3 -I sil_parity.py resolution|witness <Mode A dir> <A.sil> <Mode C dir> <C.sil> <out file> [<min refs>]
#
# Both SIL files are canonical SIL of the whole app (swiftc -emit-sil -g -Xllvm -sil-print-debuginfo
# -wmo, module name App), so every instruction carries the source location it came from, and every
# @_transparent wrapper of ביבליאָטעק has been inlined by the mandatory passes: a Yiddish call shows
# up as a reference to the very declaration the wrapper forwards to, located at the call site. No
# manifest is read: the library's own code tells where each wrapper goes.
#
# The app's own names differ between the modes (Book / ״בוך). They are matched by aligning the two
# sources token by token, line by line (A↔B↔C keep lines, §0): every pair of words at the same place
# is joined in one class (union-find), and every identifier of a demangled symbol or a SIL decl ref
# is replaced by its class. A wrong sense that compiles therefore stays visible: the declaration a
# call reaches must be the same one, after renaming the app's names only.
#
# resolution (W09x.11): for every source line (file stem, line), the multiset of declarations
# referred to there (function_ref and friends: every @$s… symbol, demangled; every #Decl.ref of
# class_method, witness_method, struct_extract, keypath components …) must be equal. References to
# default-argument generators are left out on both sides (a wrapper redeclares the defaults) and
# counted.
# witness (W09x.12): for every sil_witness_table of the app module, every entry must be witnessed the
# same way. A witness thunk's first callee is the witness; a witness of the app's own module is
# identified by its declaration's line (sil_scope of the callee) and its normalized name, so a
# requirement that falls to a protocol extension's default, or to a synthesized declaration on
# another line, is a difference.
# Writes the report to <out file>; the last line printed says why it fails.
import collections, os, re, subprocess, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize, word_char, word_start

mode, a_dir, a_sil, c_dir, c_sil, out_path = sys.argv[1:7]
min_refs = int(sys.argv[7]) if len(sys.argv) > 7 else 1
report = open(out_path, "w", encoding="utf-8")
def say(msg):
    print(msg)
    report.write(msg + "\n")

# ---- 1. alignment of the app's names -------------------------------------------------------
parent = {}
def find(x):
    while parent.get(x, x) != x:
        parent[x] = parent.get(parent[x], parent[x])
        x = parent[x]
    return x
def union(a, b):
    ra, rb = find(a), find(b)
    if ra != rb:
        # keep the ASCII (English) spelling as the representative where there is one
        if rb.isascii() and not ra.isascii():
            ra, rb = rb, ra
        parent[rb] = ra
        parent.setdefault(ra, ra)

def code_lines(path, header):
    toks = tokenize(open(path, encoding="utf-8", newline="").read(), "swift")
    lines = collections.defaultdict(list)
    for t in toks:
        if t.kind in ("ws", "nl", "marker", "line_comment", "block_comment", "str_text"):
            continue
        if t.kind == "pound" and t.text == "#sourceLocation":
            continue
        lines[t.line - header].append(t)
    return lines

def stems(d):
    out = {}
    for dp, _dn, fn in os.walk(d):
        for f in fn:
            if f.endswith(".swift") and f != "_GikhImplicitImports.swift":
                out[os.path.splitext(f)[0]] = os.path.join(dp, f)
    return out

DECL = {"var", "let", "func", "case", "struct", "enum", "class", "actor", "typealias", "protocol",
        "associatedtype", "macro", "init", "subscript"}
def declared_names(path):
    """The names the app declares in a Mode A file (review M3): the word after a declaring keyword,
    every name of `case a, b`, and the argument labels and parameter names of every func, init,
    subscript, macro and enum case with a parameter list."""
    toks = [t for t in tokenize(open(path, encoding="utf-8", newline="").read(), "swift")
            if t.kind not in ("ws", "nl", "marker", "line_comment", "block_comment")]
    out = set()
    for i, t in enumerate(toks):
        if t.kind != "word" or t.text not in DECL:
            continue
        j = i + 1
        if t.text not in ("init", "subscript"):
            if j >= len(toks) or toks[j].kind != "word":
                continue
            out.add(toks[j].text.strip("`"))
            j += 1
            if t.text == "case":     # case a, b, c   (not `case .x` or `case let`)
                k = j
                while k + 1 < len(toks) and toks[k].text == "," and toks[k + 1].kind == "word" and toks[k].line == t.line:
                    out.add(toks[k + 1].text.strip("`"))
                    k += 2
        if t.text not in ("func", "init", "subscript", "macro", "case"):
            continue
        if j < len(toks) and toks[j].text in ("?", "!"):
            j += 1
        if j < len(toks) and toks[j].text == "<":   # generic parameters
            depth = 0
            while j < len(toks):
                depth += toks[j].text.count("<") - toks[j].text.count(">")
                j += 1
                if depth <= 0:
                    break
        if j >= len(toks) or toks[j].text != "(":
            continue
        depth, k = 0, j
        while k < len(toks):
            x = toks[k]
            if x.text in ("(", "[") and x.kind == "punct":
                depth += 1
            elif x.text in (")", "]") and x.kind == "punct":
                depth -= 1
                if depth == 0:
                    break
            elif depth == 1 and x.kind == "word" and x.text != "_":
                nxt = toks[k + 1] if k + 1 < len(toks) else None
                nxt2 = toks[k + 2] if k + 2 < len(toks) else None
                if (nxt is not None and nxt.text == ":") or (nxt is not None and nxt.kind == "word" and nxt2 is not None and nxt2.text == ":"):
                    out.add(x.text.strip("`"))
            k += 1
    return out

import difflib
a_files, c_files = stems(a_dir), stems(c_dir)
if set(a_files) != set(c_files):
    say("the Mode A and Mode C files differ: only A %s, only C %s" % (sorted(set(a_files) - set(c_files)), sorted(set(c_files) - set(a_files))))
    say("the two modes do not have the same files"); sys.exit(1)
declared = set()
for path in a_files.values():
    declared |= declared_names(path)
pairs = 0
unaligned_lines = 0
for stem in sorted(a_files):
    al = code_lines(a_files[stem], 0)
    ctext = open(c_files[stem], encoding="utf-8", newline="").read()
    cl = code_lines(c_files[stem], 1 if ctext.startswith("#sourceLocation(") else 0)
    for n in set(al) | set(cl):
        at, ct = al.get(n, []), cl.get(n, [])
        shape = lambda t: "W" if t.kind == "word" else t.text
        sm = difflib.SequenceMatcher(a=[shape(t) for t in at], b=[shape(t) for t in ct], autojunk=False)
        if sm.ratio() < 1.0:
            unaligned_lines += 1
        for op, i1, i2, j1, j2 in sm.get_opcodes():
            if op != "equal":
                continue
            for x, y in zip(at[i1:i2], ct[j1:j2]):
                # Only the app's own names are mapped (review M3): a framework name needs no
                # mapping (every wrapper is inlined, so Mode C's SIL names the English declaration),
                # and mapping it could put two English names in one class and hide a wrong sense.
                if x.kind == "word" and y.kind == "word" and x.text != y.text and x.text.strip("`") in declared:
                    union(x.text.strip("`"), y.text.strip("`"))
                    pairs += 1
classes = collections.defaultdict(set)
for k in list(parent):
    classes[find(k)].add(k)
merged = [sorted(v) for v in classes.values() if sum(1 for w in v if w.isascii()) > 1]
say("alignment: %d declared names of the app, %d word pairs, %d name classes; %d lines whose token shapes differ between A and C"
    % (len(declared), pairs, len(classes), unaligned_lines))
alignment_problems = []
for m in sorted(merged):
    english = [w for w in m if w.isascii()]
    say("  one class holds several English names (a difference between them cannot be seen): %s" % " ".join(m))
    if not all(w in declared for w in english):
        alignment_problems.append("one Yiddish name stands for several English names %s, not all declared by the app" % english)

def sub_idents(text, fn):
    """Replaces every identifier of a demangled name (Swift's word characters and $)."""
    out, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if word_start(c) or c == "$":
            j = i + 1
            while j < n and (word_char(text[j]) or text[j] == "$"):
                j += 1
            out.append(fn(text[i:j]))
            i = j
        elif "0" <= c <= "9":
            j = i + 1
            while j < n and word_char(text[j]):
                j += 1
            out.append(text[i:j])
            i = j
        else:
            out.append(c)
            i += 1
    return "".join(out)
def norm_ident(w):
    if w in parent:
        return find(w)
    for prefix in ("$_", "_$", "$", "_"):
        if w.startswith(prefix) and w[len(prefix):] in parent:
            return prefix + find(w[len(prefix):])
    return w
def normalize(text):
    text = re.sub(r" in _[0-9A-F]{32}", "", text)            # private discriminators (file hashes)
    text = re.sub(r"\(extension in [^)]*\):", "(extension):", text)
    return sub_idents(text, norm_ident)

# ---- 2. SIL ------------------------------------------------------------------------------------
SYM = re.compile(r"@(\$s[0-9A-Za-z_$]+)")
DECLREF = re.compile(r"#([^\s,:;()<>\[\]{}$%@\"]+)")
LOC = re.compile(r'loc (\*\s*)?"((?:[^"\\]|\\.)*)":(\d+):(\d+)')
STRING = re.compile(r'"(?:[^"\\]|\\.)*"')
MACRO_PREFIX = "@__swiftmacro_"
QUOTED_SYM = re.compile(r'"(\$s[0-9A-Za-z_$]+)"')

class Sil:
    def __init__(self, path):
        self.functions = {}     # name -> list of lines
        self.def_loc = {}       # name -> (stem, line)
        self.tables = []        # (header, [entries])
        cur, body = None, []
        table = None
        for line in open(path, encoding="utf-8", errors="replace"):
            line = line.rstrip("\n")
            m = re.match(r"^sil_scope \d+ \{ loc \"((?:[^\"\\]|\\.)*)\":(\d+):\d+ parent @(\$s\S+) :", line)
            if m and m.group(3) not in self.def_loc:
                self.def_loc[m.group(3)] = (os.path.splitext(os.path.basename(m.group(1)))[0], int(m.group(2)))
                continue
            if cur is None and table is None:
                m = re.match(r"^sil\b.*? @(\$s[0-9A-Za-z_$]+) : .*\{\s*$", line)
                if m:
                    cur, body = m.group(1), []
                    continue
                m = re.match(r"^sil_witness_table (?:\w+ )?(.*) \{\s*$", line)
                if m:
                    table = (m.group(1), [])
                    continue
            elif cur is not None:
                if line.startswith("} // end sil function"):
                    self.functions[cur] = body
                    cur = None
                else:
                    body.append(line)
            elif table is not None:
                if line.strip() == "}":
                    self.tables.append(table)
                    table = None
                else:
                    table[1].append(line.strip())
        self.symbols = set()
        for lines in self.functions.values():
            for l in lines:
                self.symbols.update(SYM.findall(STRING.sub('""', l)))
        for _h, entries in self.tables:
            for e in entries:
                self.symbols.update(SYM.findall(e))
                self.symbols.update(QUOTED_SYM.findall(e))
        self.symbols.update(self.functions)
        for stem, _line in self.def_loc.values():
            if stem.startswith(MACRO_PREFIX):
                self.symbols.add("$s" + stem[len(MACRO_PREFIX):])

A, C = Sil(a_sil), Sil(c_sil)
names = sorted(A.symbols | C.symbols)
dem = subprocess.run(["xcrun", "swift-demangle", "--compact"], input="\n".join(names) + "\n",
                     capture_output=True, text=True, check=True).stdout.split("\n")
demangled = dict(zip(names, dem))

def refs_of(line):
    m = LOC.search(line)
    if not m:
        return None, []
    path = m.group(2)
    stem = os.path.splitext(os.path.basename(path))[0]
    body = STRING.sub('""', line.split(", loc ")[0])
    body = re.sub(r"\s//.*$", "", body)
    out = [("sym", s) for s in SYM.findall(body)] + [("decl", d.strip("`")) for d in DECLREF.findall(body)]
    return (stem, int(m.group(3)), bool(m.group(1))), out

def per_line(sil, app_stems):
    global auto
    table = collections.defaultdict(collections.Counter)
    skipped = 0
    for fname, lines in sil.functions.items():
        for l in lines:
            if l.lstrip().startswith("//"):
                continue
            where, refs = refs_of(l)
            if not where or where[0] not in app_stems:
                continue
            if where[2]:
                auto += 1   # `loc *`: compiler-generated code (witness thunks …), W09x.12's business
                continue
            for kind, r in refs:
                text = demangled.get(r, r) if kind == "sym" else "#" + r
                if "default argument" in text:
                    skipped += 1
                    continue
                table[(where[0], where[1])][normalize(text)] += 1
    return table, skipped

app_stems = set(a_files)
auto = 0
problems = list(alignment_problems)

if mode == "resolution":
    ta, sa = per_line(A, app_stems)
    tc, sc = per_line(C, app_stems)
    total = sum(sum(c.values()) for c in ta.values())
    differing = 0
    for key in sorted(set(ta) | set(tc)):
        if ta.get(key, collections.Counter()) != tc.get(key, collections.Counter()):
            differing += 1
            only_a = ta.get(key, collections.Counter()) - tc.get(key, collections.Counter())
            only_c = tc.get(key, collections.Counter()) - ta.get(key, collections.Counter())
            say("%s:%d: differs" % key)
            for r in sorted(only_a.elements()):
                say("    Mode A only: %s" % r)
            for r in sorted(only_c.elements()):
                say("    Mode C only: %s" % r)
            if not problems:
                first = (sorted(only_a.elements()) or ["-"])[0]
                problems.append("%s:%d resolves differently (Mode A: %s; Mode C: %s)" % (key[0], key[1], first, (sorted(only_c.elements()) or ["-"])[0]))
    say("resolution: %d references on %d lines of Mode A compared (Mode C: %d); default-argument references left out: A %d, C %d"
        % (total, len(ta), sum(sum(c.values()) for c in tc.values()), sa, sc))
    if total < min_refs:
        problems.append("only %d references were compared, fewer than the floor %d (did the SIL carry locations?)" % (total, min_refs))
    if differing:
        problems.insert(0, "%d source lines resolve to other declarations in Mode C than in Mode A; first: %s" % (differing, problems[0] if problems else "?"))
else:
    def witness(sil, thunk):
        for l in sil.functions.get(thunk, []):
            if l.lstrip().startswith("//"):
                continue
            body = STRING.sub('""', l.split(", loc ")[0])
            m = re.search(r"= (function_ref|dynamic_function_ref) @(\$s[0-9A-Za-z_$]+)", body)
            if m:
                callee = m.group(2)
                d = demangled.get(callee, callee)
                if re.match(r"^(static )?App\.", d) or " in App" in d.split(" : ")[0] or d.startswith("closure") or callee.startswith("$s3App"):
                    stem, line = sil.def_loc.get(callee, ("?", 0))
                    if stem.startswith(MACRO_PREFIX):  # a macro expansion buffer: named after the expanded declaration
                        stem = "macro(%s)" % normalize(demangled.get("$s" + stem[len(MACRO_PREFIX):], stem))
                    return "app %s:%d %s" % (stem, line, normalize(d))
                return "outside %s" % normalize(d)
            m = re.search(r"= (class_method|witness_method|objc_method) .*?#([^\s,:]+)", body)
            if m:
                return "%s #%s" % (m.group(1), normalize(m.group(2)))
        return "no callee"
    def tables(sil):
        out = {}
        for header, entries in sil.tables:
            if not header.endswith("module App"):
                continue
            h = normalize(header)
            rows = collections.Counter()
            for e in entries:
                m = re.match(r"^method (#\S+): .* : @(\$s[0-9A-Za-z_$]+)", e)
                if m:
                    req = re.sub(r" in conformance .*$", "", normalize(demangled.get(m.group(2), m.group(2))))
                    rows[(req, witness(sil, m.group(2)))] += 1
                else:
                    e = QUOTED_SYM.sub(lambda q: '"%s"' % demangled.get(q.group(1), q.group(1)), re.sub(r"\s*//.*$", "", e))
                    rows[(normalize(e), "")] += 1
            out[h] = rows
        return out
    wa, wc = tables(A), tables(C)
    entries = sum(sum(r.values()) for r in wa.values())
    app_witnesses = sum(n for r in wa.values() for (req, w), n in r.items() if w.startswith("app "))
    for h in sorted(set(wa) | set(wc)):
        ra, rc = wa.get(h), wc.get(h)
        if ra is None or rc is None:
            say("witness table %s exists only in Mode %s" % (h, "C" if ra is None else "A"))
            problems.append("the conformance %s exists only in Mode %s" % (h, "C" if ra is None else "A"))
            continue
        if ra != rc:
            only_a, only_c = ra - rc, rc - ra
            say("witness table %s differs:" % h)
            for (req, w) in sorted(only_a.elements()):
                say("    Mode A: %s  <-  %s" % (req, w))
            for (req, w) in sorted(only_c.elements()):
                say("    Mode C: %s  <-  %s" % (req, w))
            req_c = {r: w for (r, w) in only_c.elements()}
            for (req, w) in sorted(only_a.elements()):
                problems.append("%s: %s is witnessed by %s in Mode A but by %s in Mode C" % (h.split(" module ")[0], req, w, req_c.get(req, "nothing")))
    say("witnesses: %d witness tables, %d entries in Mode A compared, %d of them witnessed by the app's own declarations" % (len(wa), entries, app_witnesses))
    if entries < min_refs:
        problems.append("only %d witness-table entries were compared, fewer than the floor %d" % (entries, min_refs))
    if problems:
        problems.insert(0, "%d requirements are witnessed differently in Mode C; first: %s" % (len(problems), problems[0]))

report.close()
if problems:
    print(problems[0])
    sys.exit(1)
print("Mode C %s as Mode A does" % ("resolves every reference" if mode == "resolution" else "witnesses every requirement"))
