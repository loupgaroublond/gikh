# W09x.11 and W09x.12 (docs/w09-test-plan.md §2.2, Q21): Mode C means what Mode A means.
# name: W09x.11/.12: Mode C resolves and witnesses as Mode A does, compared in canonical SIL
#
#   python3 -I sil_parity.py resolution|witness <Mode A dir> <A.sil> <Mode C dir> <C.sil> <out file> [<min refs> [<C raw .sil>]] [--known <list>]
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
# counted. A wrapper's generator is itself inlined at the call, so with Mode C's raw SIL (-emit-silgen)
# given, what the generators called on a line make is left out of Mode C's surplus too, up to the
# number of times they make it (task 0147, P3). Whether a redeclared default has the original's
# value is NOT compared here. Names are compared without the prefixes of a back-deployment thunk
# and of a generic specialization (P1), and with the opaque result type of a wrapper written as its
# original's (P2: a wrapper's `some View` carries the wrapper's name; the wrapper's body says which
# original it forwards to).
# With --known <list> (resolution only; task 0184): a differing line passes when the app's reviewed
# known-differences list names it with exactly the references that differ; an unlisted line, a listed line
# that differs otherwise, a stale entry and a malformed list fail (known_differences.py says how).
# Task 0169: a differing line on which every `keypath` instruction of both modes is used only by reference
# counting and the closure conversion of a key path passed as a function gets the line
# `    key paths: only converted to closures`; only such a line may list KEYPATH-AS-FUNCTION.
# The app's declared names (review M3) are also every name of a `let`/`var` list (`let a: T, b: U`) and the
# generic parameters of a declaration (`struct S<Content: View>`), task 0184: an own name that differs only
# by translation is not a difference.
# witness (W09x.12): for every sil_witness_table of the app module, every entry must be witnessed the
# same way. A witness thunk's first callee is the witness; a witness of the app's own module is
# identified by its declaration's line (sil_scope of the callee) and its normalized name, so a
# requirement that falls to a protocol extension's default, or to a synthesized declaration on
# another line, is a difference. A thunk into which a stored property's getter has been inlined is
# witnessed by that getter (task 0153, P4).
# Writes the report to <out file>; the last line printed says why it fails.
import collections, os, re, subprocess, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize, word_char, word_start

argv = list(sys.argv)
known_path = None   # task 0184: the app's reviewed known-differences list
if "--known" in argv:
    i = argv.index("--known")
    if i + 1 >= len(argv):
        print("--known wants the path of a known-differences list"); sys.exit(2)
    known_path = argv[i + 1]
    del argv[i:i + 2]
mode, a_dir, a_sil, c_dir, c_sil, out_path = argv[1:7]
min_refs = int(argv[7]) if len(argv) > 7 else 1
c_raw_sil = argv[8] if len(argv) > 8 else None   # Mode C's raw SIL (-emit-silgen), for the wrappers' default arguments
if known_path is not None and mode != "resolution":
    print("--known is read by the resolution comparison only"); sys.exit(2)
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
    subscript, macro and enum case with a parameter list. Task 0184: also every further name of a
    `let`/`var` list (`let a: T, b: U`, `var a = 1, b = 2`), and every generic parameter of a declaration
    (`struct S<Content: View>`, `func f<T, U>`)."""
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
            if t.text in ("let", "var"):   # task 0184: `let a: T, b: U` on the declaration's line
                depth, k = 0, j
                while k + 2 < len(toks) and toks[k].line == t.line:
                    x = toks[k]
                    if x.kind == "punct" or x.text in ("<", ">", ">>"):
                        depth += sum(x.text.count(o) for o in "([{<") - sum(x.text.count(o) for o in ")]}>")
                    if depth < 0 or (depth == 0 and x.text == "{"):
                        break
                    if depth == 0 and x.text == "," and toks[k + 1].kind == "word" and toks[k + 2].text in (":", "="):
                        out.add(toks[k + 1].text.strip("`"))
                    k += 1
            if t.text == "case":     # case a, b, c   (not `case .x` or `case let`)
                k = j
                while k + 1 < len(toks) and toks[k].text == "," and toks[k + 1].kind == "word" and toks[k].line == t.line:
                    out.add(toks[k + 1].text.strip("`"))
                    k += 2
        if j < len(toks) and toks[j].text == "<" and t.text not in ("var", "let", "case"):
            # task 0184: generic parameters, the word after `<` or after a `,` at the first depth
            depth, k = 0, j
            while k < len(toks):
                x = toks[k]
                depth += x.text.count("<") - x.text.count(">")
                if depth <= 0:
                    break
                if depth == 1 and x.kind == "word" and toks[k - 1].text in ("<", ","):
                    out.add(x.text.strip("`"))
                k += 1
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
# Task 0227: the name of a macro written after `@` or `#` at the same place in both modes (`@Model` /
# `@״מאָדעל`, a macro ביבליאָטעק declares under its Yiddish name). Used only to name a macro expansion
# buffer in the witness comparison (`member macro @״מאָדעל expansion #1 of Author`), never joined to the
# classes of the app's own names.
macro_names = {}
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
            for off, (x, y) in enumerate(zip(at[i1:i2], ct[j1:j2])):
                ia, ic = i1 + off, j1 + off
                if (x.kind == "word" and y.kind == "word" and x.text != y.text and ia > 0 and ic > 0
                        and at[ia - 1].text in ("@", "#") and ct[ic - 1].text == at[ia - 1].text):
                    macro_names.setdefault(y.text.strip("`"), x.text.strip("`"))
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
say("macro names: %s" % " ".join("%s→%s" % kv for kv in sorted(macro_names.items())))
alignment_problems = []
for m in sorted(merged):
    english = [w for w in m if w.isascii()]
    say("  one class holds several English names (a difference between them cannot be seen): %s" % " ".join(m))
    if not all(w in declared for w in english):
        alignment_problems.append("one Yiddish name stands for several English names %s, not all declared by the app" % english)
    else:   # task 0184 review: N1/N2 declare more names; a wrong own name must not pass unseen
        alignment_problems.append("one Yiddish name stands for several English names the app declares %s: a difference between them cannot be seen" % english)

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
THUNK_PREFIX = re.compile(r"^(?:back deployment thunk for |generic specialization <[^>]*(?:<[^>]*>[^>]*)*> of )+")
OPAQUE_OPEN = "<<opaque return type of "
OPAQUE_CLOSE = re.compile(r">>\.\d+")
OPAQUE_ORIGIN = {}   # a wrapper's demangled name -> its original's; filled once the SIL is read
def opaque_to_origin(text):
    """In `<<opaque return type of X>>.N`, a library wrapper X is replaced by the declaration its
    body forwards to: a wrapper's `some View` has the wrapper's name in it, the original's has the
    original's, and the wrapper is transparent, so the two are the same type. The type ends at the
    `>>.N` that closes its own opener (X may hold `>>` of generics). Anything else stays as it is,
    so an opaque type that is not mapped is compared by its name."""
    out, i = [], 0
    while True:
        j = text.find(OPAQUE_OPEN, i)
        if j < 0:
            out.append(text[i:]); break
        out.append(text[i:j]); depth, k, end = 0, j, None
        while k < len(text):
            if text.startswith(OPAQUE_OPEN, k):
                depth += 1; k += len(OPAQUE_OPEN); continue
            m = OPAQUE_CLOSE.match(text, k)
            if m:
                depth -= 1
                if depth == 0:
                    end = m; break
                k = m.end(); continue
            k += 1
        if end is None:
            out.append(text[j:]); break
        inner = text[j + len(OPAQUE_OPEN):end.start()]
        out.append(OPAQUE_OPEN + OPAQUE_ORIGIN.get(inner, inner) + end.group(0))
        i = end.end()
    return "".join(out)
def normalize(text):
    text = THUNK_PREFIX.sub("", text)
    text = opaque_to_origin(text)
    text = re.sub(r" in _[0-9A-F]{32}", "", text)            # private discriminators (file hashes)
    # Review of task 0169: an extension of the library (a module named in Yiddish) is told from the SDK's.
    # Erased, a key path or reference to the library's `Collection.צאָל` read as the standard library's
    # `Collection.count` wherever an own member joins the two names in one class (cli TextStatistics:44).
    text = re.sub(r"\(extension in ([^)]*)\):", lambda m: "(extension):" if m.group(1).isascii() else "(extension in the library):", text)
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
        self.transparent = set()  # names of the definitions marked [transparent]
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
                    if "[transparent]" in line.split(" @", 1)[0]:
                        self.transparent.add(cur)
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

# P2: a wrapper with an opaque result is a [transparent] definition outside the app whose body
# calls exactly one declaration with an opaque result; that one is its original. The library's own
# code says where the wrapper goes, as for every other reference; no manifest is read.
OPAQUE_RESULT = re.compile(r"(?:-> some|: some)$")
def opaque_origins(sil):
    out = {}
    for sym in sil.transparent:
        d = demangled.get(sym, sym)
        if sym.startswith("$s3App") or not OPAQUE_RESULT.search(d):
            continue
        callees = set()
        for l in sil.functions[sym]:
            if l.lstrip().startswith("//"):
                continue
            for r in SYM.findall(STRING.sub('""', l.split(", loc ")[0])):
                dr = demangled.get(r, r)
                if OPAQUE_RESULT.search(dr):
                    callees.add(dr)
        if len(callees) == 1:
            origin = callees.pop()
            out[d] = origin
            # the opaque type of a property is named after the property, not after its getter
            out[d.replace(".getter : some", " : some")] = origin.replace(".getter : some", " : some")
    return out
OPAQUE_ORIGIN.update(opaque_origins(A)); OPAQUE_ORIGIN.update(opaque_origins(C))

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

def per_line(sil, app_stems, holders=None):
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
                if holders is not None:
                    holders[(where[0], where[1], normalize(text))].add(fname)
    return table, skipped

KEYPATH_DEF = re.compile(r"^\s*(%\d+) = keypath ")
VALUE_DEF = re.compile(r"^\s*(%\d+) = ")
INSTR_ID = re.compile(r"// id: (%\d+)")
USERS = re.compile(r"// users?: (%\d+(?:, %\d+)*)")
RC_ONLY = re.compile(r"^\s*(?:strong_retain|strong_release|retain_value|release_value|destroy_value|debug_value) ")
ON_STACK_PA = re.compile(r"= partial_apply \[callee_guaranteed\] \[on_stack\] (%\d+)\(")
FUNC_REF = re.compile(r"= function_ref @(\$s[0-9A-Za-z_$]+)")
MARK_DEP_ON = re.compile(r"= mark_dependence (?:\[[a-z_]+\] )?%\d+ on (%\d+)")

KP_CAPTURE = re.compile(r'^\s*debug_value (%\d+), let, name "\$kp\$"')
GET_AT_KP = re.compile(r"^\s*(%\d+) = function_ref @swift_getAtKeyPath ")

def keypath_thunk(sil, fname):
    """The compiler's closure for a key-path literal passed as a function: its capture is the synthesized
    `$kp$`, and it hands it only to swift_getAtKeyPath (and to reference counting). An autoclosure or a curry
    thunk is an `implicit closure` too, and may capture a key path and use it as a value (review of 0169)."""
    body = [l for l in sil.functions.get(fname, []) if not l.lstrip().startswith(("//", "bb"))]
    caps = [m.group(1) for m in map(KP_CAPTURE.match, body) if m]
    if len(caps) != 1:
        return False
    kp = re.compile(r"%s(?!\d)" % re.escape(caps[0]))
    gets = {m.group(1) for m in map(GET_AT_KP.match, body) if m}
    reads = 0
    for l in body:
        code = l.split(" //", 1)[0]
        if not kp.search(code) or KP_CAPTURE.match(l) or RC_ONLY.match(l):
            continue
        a = re.match(r"^\s*(?:%\d+ = )?apply (%\d+)<", code)
        if a and a.group(1) in gets:
            reads += 1
            continue
        return False
    return reads >= 1

def keypaths_by_line(sil, app_stems):
    """Task 0169 (KEYPATH-AS-FUNCTION): per source line, [key-path instructions, those whose value is used
    otherwise than by the closure conversion]. A key-path literal written as the argument of a function-typed
    parameter becomes a `keypath` instruction whose only users are reference counting and one
    `partial_apply [on_stack]` of the compiler's `implicit closure` (the closure applies the key path and
    is itself not escaping), and a `mark_dependence … on` the key path. Any other user (a store, a call that takes the KeyPath, a conversion, an
    escaping closure) counts as a value use. Lines without a location are not counted."""
    out = collections.defaultdict(lambda: [0, 0])
    for _fname, lines in sil.functions.items():
        defs = {}
        for l in lines:
            m = VALUE_DEF.match(l) or INSTR_ID.search(l)
            if m:
                defs[m.group(1)] = l
        for l in lines:
            m = KEYPATH_DEF.match(l)
            if not m:
                continue
            where, _refs = refs_of(l)
            if not where or where[0] not in app_stems:
                continue
            key = (where[0], where[1])
            out[key][0] += 1
            users = USERS.search(l)
            closures = 0
            value_use = False
            for u in (users.group(1).split(", ") if users else []):
                ul = defs.get(u, "")
                if RC_ONLY.match(ul):
                    continue
                dep = MARK_DEP_ON.search(ul)
                if dep and dep.group(1) == m.group(1):
                    continue   # the closure depends on the key path's lifetime; no use of its value
                pa = ON_STACK_PA.search(ul)
                fr = FUNC_REF.search(defs.get(pa.group(1), "")) if pa else None
                if fr and demangled.get(fr.group(1), "").startswith("implicit closure #") and keypath_thunk(sil, fr.group(1)):
                    closures += 1
                    continue
                value_use = True
            if value_use or closures != 1:
                out[key][1] += 1
    return out

def wrapper_default_refs(raw_path, sil):
    """Per source line of Mode C: the references made by the default-argument generators of library
    wrappers that the line calls. In raw SIL the call is still a reference to the generator
    (`default argument N of <wrapper>`); in canonical SIL its body has been inlined at the call. The
    generator's body is taken from the canonical SIL, where it is defined. A generator counts as a
    wrapper's when it is not the app's own and is [transparent] (the SDK's are not)."""
    out = collections.defaultdict(collections.Counter)
    if not raw_path:
        return out
    raw_syms = set()
    lines = []
    for l in open(raw_path, encoding="utf-8", errors="replace"):
        if "function_ref @$s" in l and not l.lstrip().startswith("//"):
            where, refs = refs_of(l.rstrip("\n"))
            if where:
                lines.append((where, [r for k, r in refs if k == "sym"]))
                raw_syms.update(r for k, r in refs if k == "sym")
    unknown = sorted(raw_syms - set(demangled))
    if unknown:
        d = subprocess.run(["xcrun", "swift-demangle", "--compact"], input="\n".join(unknown) + "\n",
                           capture_output=True, text=True, check=True).stdout.split("\n")
        demangled.update(zip(unknown, d))
    for where, syms in lines:
        for sym in syms:
            d = demangled.get(sym, sym)
            if not d.startswith("default argument ") or sym.startswith("$s3App") or sym not in sil.transparent:
                continue
            for bl in sil.functions[sym]:
                if bl.lstrip().startswith("//"):
                    continue
                body = re.sub(r"\s//.*$", "", STRING.sub('""', bl.split(", loc ")[0]))
                for r in SYM.findall(body):
                    out[(where[0], where[1])][normalize(demangled.get(r, r))] += 1
                for r in DECLREF.findall(body):
                    out[(where[0], where[1])][normalize("#" + r.strip("`"))] += 1
    return out

app_stems = set(a_files)
auto = 0
problems = list(alignment_problems)

if mode == "resolution":
    ta, sa = per_line(A, app_stems)
    holders = collections.defaultdict(set)
    tc, sc = per_line(C, app_stems, holders)
    # Wrappers redeclare the originals' default arguments, and their generators are inlined at the
    # call. A reference that only Mode C has on a line is left out when a wrapper's default-argument
    # generator called on that line (seen in raw SIL) makes it, and no more often than the generators
    # called there make it: once per call in raw SIL, times the number of functions of the canonical
    # SIL that hold the reference on that line (a property's initial value is inlined into every
    # initialiser). What is beyond that stays and is reported. Nothing Mode A has is ever left out.
    inlined_defaults = 0
    for key, refs in wrapper_default_refs(c_raw_sil, C).items():
        surplus = tc.get(key, collections.Counter()) - ta.get(key, collections.Counter())
        for r, n in surplus.items():
            if r in refs:
                n = min(n, refs[r] * max(1, len(holders[(key[0], key[1], r)])))
                tc[key][r] -= n
                inlined_defaults += n
                if tc[key][r] <= 0:
                    del tc[key][r]
        if key in tc and not tc[key] and key not in ta:
            del tc[key]
    say("default arguments of wrappers inlined in Mode C and left out: %d references; opaque result types of wrappers mapped to their originals': %d"
        % (inlined_defaults, len(set(OPAQUE_ORIGIN.values()))))
    total = sum(sum(c.values()) for c in ta.values())
    # Task 0169: the lines on which every key path of both modes is only converted to a closure.
    kpa, kpc = keypaths_by_line(A, app_stems), keypaths_by_line(C, app_stems)
    closure_only = {k for k in set(kpa) & set(kpc) if kpa[k][0] and kpc[k][0] and not kpa[k][1] and not kpc[k][1]}
    differing = 0
    diffs = {}   # task 0184: (stem, line) -> (only A, only C), for the known-differences list
    for key in sorted(set(ta) | set(tc)):
        if ta.get(key, collections.Counter()) != tc.get(key, collections.Counter()):
            differing += 1
            only_a = ta.get(key, collections.Counter()) - tc.get(key, collections.Counter())
            only_c = tc.get(key, collections.Counter()) - ta.get(key, collections.Counter())
            diffs[key] = (only_a, only_c)
            say("%s:%d: differs" % key)
            for r in sorted(only_a.elements()):
                say("    Mode A only: %s" % r)
            for r in sorted(only_c.elements()):
                say("    Mode C only: %s" % r)
            if key in closure_only:
                say("    key paths: only converted to closures")
            if not problems and known_path is None:
                first = (sorted(only_a.elements()) or ["-"])[0]
                problems.append("%s:%d resolves differently (Mode A: %s; Mode C: %s)" % (key[0], key[1], first, (sorted(only_c.elements()) or ["-"])[0]))
    say("resolution: %d references on %d lines of Mode A compared (Mode C: %d); default-argument references left out: A %d, C %d"
        % (total, len(ta), sum(sum(c.values()) for c in tc.values()), sa, sc))
    if total < min_refs:
        problems.append("only %d references were compared, fewer than the floor %d (did the SIL carry locations?)" % (total, min_refs))
    if known_path is not None:
        import known_differences
        k_entries, k_errors = known_differences.load(known_path)
        known_problems = known_differences.verdict(k_entries, k_errors, diffs, a_files, say, closure_only)
        problems[0:0] = known_problems
    elif differing:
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
                        # Task 0227: the expanded macro's Yiddish name is its English one (see macro_names).
                        stem = re.sub(r"macro ([@#])(\S+) expansion", lambda m: "macro %s%s expansion" % (m.group(1), macro_names.get(m.group(2), m.group(2))), stem)
                    return "app %s:%d %s" % (stem, line, normalize(d))
                return "outside %s" % normalize(d)
            m = re.search(r"= (class_method|witness_method|objc_method) .*?#([^\s,:]+)", body)
            if m:
                return "%s #%s" % (m.group(1), normalize(m.group(2)))
            # Task 0153: the transparent getter of a stored property has been inlined into the thunk
            # (it happens when the thunk itself was inlined somewhere). The witness is that getter.
            m = re.search(r"= (?:struct_element_addr|struct_extract|ref_element_addr) .*?#([^\s,:]+)", body)
            if m:
                want = "App.%s.getter : " % m.group(1).strip("`")
                for sym in sil.functions:
                    d = demangled.get(sym, sym)
                    if d.startswith(want) and sym in sil.def_loc:
                        stem, line = sil.def_loc[sym]
                        return "app %s:%d %s" % (stem, line, normalize(d))
                return "stored property #%s (its getter was not found)" % normalize(m.group(1))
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
if known_path is not None and differing:
    print("Mode C resolves every reference as Mode A does, except %d lines that the reviewed known-differences list names exactly" % differing)
else:
    print("Mode C %s as Mode A does" % ("resolves every reference" if mode == "resolution" else "witnesses every requirement"))
