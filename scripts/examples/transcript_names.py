# W09a.8 (docs/w09-test-plan.md §2.2, Q19): the Yiddish transcript is not taken on trust.
# name: W09a.8 (Q19): the Yiddish transcript differs from the English one only by derived names
#
#   python3 -I transcript_names.py <Mode A dir> <Mode B dir> <English transcript> <Yiddish transcript> <out file>
#
# The English transcript (Examples/cli/mode-a/expected-transcript.txt) is rewritten by replacing
# every name ArgumentParser derives from a declaration of the app with its Yiddish form, and the
# result must equal the Yiddish transcript (see the comparison below).
#
# The name map is read from the app itself: the Mode A regenerated from the committed .gikh and the
# committed Mode B are aligned token by token, line by line (A↔B keep lines), which is A→B's own
# name map (project dictionary plus dictionaries 1 and 2) as applied to this app. Only names the app
# declares are used (after var, let, case, struct, enum, class, actor, func, typealias).
# Derived forms, as ArgumentParser makes them (a Yiddish name has no upper case, so its kebab form
# is itself), by kind of declaration:
#   properties (var, let): --<kebab> (long flags), <kebab> (value placeholders), "<name>" (JSON keys);
#   enum cases: the bare name and kebab form, also in quotes (values typed on the command line,
#   listed in help and in error messages);
#   types conforming to a ParsableCommand protocol: the bare kebab form (command names);
#   short flags -x: the first letter of the Yiddish name, for each short flag the English text shows
#   next to a long flag of a mapped property (`-t, --top`).
# A word next to . / : - is never replaced (paths, URLs, file names).
# The comparison is block by block (a block is a `$ ` line and its output) and line by line: the
# same number of lines, each equal after runs of spaces inside it are collapsed to one, because help
# output pads its columns to the longest label and a Yiddish label has another length (review M2:
# a joined or split line fails). A block whose output is JSON is also equal when it parses to the
# same value: JSONEncoder's .sortedKeys orders Yiddish keys differently. The byte comparison is the Yiddish transcript against
# Examples/cli/expected-transcript.txt (check-8.sh); this script proves that the two transcripts
# differ only by derived names. A word of the output equal to an enum case or command name would be
# replaced too; the report lists every replacement made, for the reviewer.
import collections, difflib, os, re, sys
sys.dont_write_bytecode = True  # no __pycache__ in the tree being checked
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from swifttok import tokenize

a_dir, b_dir, en_path, yi_path, out_path = sys.argv[1:6]
out = open(out_path, "w", encoding="utf-8")
def say(msg):
    print(msg)
    out.write(msg + "\n")

SKIP = ("ws", "nl", "marker", "line_comment", "block_comment", "str_text")
def lines_of(path, mode):
    toks = tokenize(open(path, encoding="utf-8", newline="").read(), mode)
    by = collections.defaultdict(list)
    for t in toks:
        if t.kind not in SKIP:
            by[t.line].append(t)
    return by

def files(d, ext):
    found = {}
    for dp, _dn, fn in os.walk(d):
        for f in fn:
            if f.endswith(ext):
                found[f[: -len(ext)]] = os.path.join(dp, f)
    return found

DECL = {"var", "let", "case", "struct", "enum", "class", "actor", "func", "typealias"}
af, bf = files(a_dir, ".swift"), files(b_dir, ".gikh")
if set(af) != set(bf):
    say("Mode A and Mode B have different files: %s / %s" % (sorted(af), sorted(bf)))
    say("the name map cannot be read"); sys.exit(1)
declared = set()
case_names = set()  # enum cases: their raw values are typed and listed bare
command_types = set()  # ParsableCommand types: their command names are derived from the type name
properties = set()  # var/let: flags, placeholders and JSON keys are derived from them
pairs = collections.defaultdict(collections.Counter)
for stem in sorted(af):
    al, bl = lines_of(af[stem], "swift"), lines_of(bf[stem], "B")
    for n, toks in al.items():
        # declared names: the word after a declaring keyword; in `case a, b` every word after a comma
        in_case = False
        depth = 0
        for i, t in enumerate(toks):
            if t.kind == "punct" and t.text in "([":
                depth += 1
            elif t.kind == "punct" and t.text in ")]":
                depth -= 1
            if t.kind == "word" and t.text in DECL and i + 1 < len(toks) and toks[i + 1].kind == "word":
                declared.add(toks[i + 1].text.strip("`"))
                if t.text in ("var", "let"):
                    properties.add(toks[i + 1].text.strip("`"))
                in_case = t.text == "case" and i == 0
                if in_case:
                    case_names.add(toks[i + 1].text.strip("`"))
                if t.text in ("struct", "class") and any(x.kind == "word" and x.text.endswith("ParsableCommand") for x in toks[i + 2:]):
                    command_types.add(toks[i + 1].text.strip("`"))
            elif in_case and depth == 0 and t.text == "," and i + 1 < len(toks) and toks[i + 1].kind == "word":
                declared.add(toks[i + 1].text.strip("`"))
                case_names.add(toks[i + 1].text.strip("`"))
            elif t.text in ("=", ":", "{"):
                in_case = False
        bt = bl.get(n, [])
        shape = lambda t: "W" if t.kind == "word" else (t.kind if t.kind in ("keyslash", "op") else t.text)
        sm = difflib.SequenceMatcher(a=[shape(t) for t in toks], b=[shape(t) for t in bt], autojunk=False)
        for op, i1, i2, j1, j2 in sm.get_opcodes():
            if op == "equal":
                for x, y in zip(toks[i1:i2], bt[j1:j2]):
                    if x.kind == "word" and y.kind == "word":
                        pairs[x.text.strip("`")][y.text.strip("`")] += 1

def kebab(name):
    # ArgumentParser's convertedToSnakeCase(separator: "-") for ASCII names
    out_, prev_lower = [], False
    for i, c in enumerate(name):
        if c.isupper():
            nxt = name[i + 1] if i + 1 < len(name) else ""
            if out_ and (prev_lower or (nxt.islower() and out_[-1] != "-")):
                out_.append("-")
            out_.append(c.lower())
            prev_lower = False
        else:
            out_.append(c)
            prev_lower = c.islower() or c.isdigit()
    return "".join(out_)

names = {}
for en in sorted(declared):
    ys = pairs.get(en)
    if not ys:
        continue
    y, _count = ys.most_common(1)[0]
    if len(ys) > 1:
        say("note: %s is aligned with several names %s; using %s" % (en, dict(ys), y))
    if y != en:
        names[en] = y
say("name map: %d declared names of the app have a Yiddish form" % len(names))
for en in sorted(names):
    say("  %s -> %s" % (en, names[en]))

en_text = open(en_path, encoding="utf-8").read()
yi_text = open(yi_path, encoding="utf-8").read()

# short flags: "-x, --long" in the English text
shorts = {}
for m in re.finditer(r"(?<![\w-])-([A-Za-z]), --([a-z][a-z0-9-]*)", en_text):
    for en, y in names.items():
        if kebab(en) == m.group(2):
            shorts["-" + m.group(1)] = "-" + y[0]
replacements = collections.Counter()
def sub_all(text):
    # By kind, in this order of precedence when two names give the same text (a property `style`
    # and its type `Style` both give `style`): properties (flags, placeholders, JSON keys), enum
    # cases (values, bare and quoted), command types (command names, bare).
    table = {}
    def add(form, y):
        if form in table and table[form] != y:
            say("note: %s could be %s or %s; using %s" % (form, table[form], y, table[form]))
        table.setdefault(form, y)
    for en, y in sorted(names.items()):
        if en in properties:
            k = kebab(en)
            for f, g in (("--" + k, "--" + y), ("<" + k + ">", "<" + y + ">"), ('"' + en + '"', '"' + y + '"')):
                add(f, g)
    for en, y in sorted(names.items()):
        if en in case_names:
            for f in (kebab(en), en):
                for q in ("", "'", '"'):
                    add(q + f + q, q + y + q)
    for en, y in sorted(names.items()):
        if en in command_types:
            add(kebab(en), y)
    for f, g in shorts.items():
        add(f, g)
    # longest first, as whole words (not inside a longer Latin word, flag or path)
    forms = sorted(table.items(), key=lambda f: -len(f[0]))
    pattern = re.compile("|".join("(?<![A-Za-z0-9_./:-])" + re.escape(f) + "(?![A-Za-z0-9_./:-])" for f, _ in forms)) if forms else None
    def rep(m):
        replacements[(m.group(0), table[m.group(0)])] += 1
        return table[m.group(0)]
    return pattern.sub(rep, text) if pattern else text

derived = sub_all(en_text)
say("replacements made in the English transcript (%d):" % sum(replacements.values()))
for (a, b), n in sorted(replacements.items()):
    say("  %s -> %s  (%d)" % (a, b, n))
# Compared block by block (a block is a `$ ` command line and its output), line by line (see the
# header). A block that differs is still equal when its output is JSON that parses to the same
# value: JSONEncoder's .sortedKeys orders Yiddish keys differently from English ones.
import json
def blocks(text):
    out_, cur = [], []
    for l in text.split("\n"):
        if l.startswith("$ ") and cur:
            out_.append(cur)
            cur = []
        cur.append(l)
    out_.append(cur)
    return out_
def json_value(block):
    body = "\n".join(l for l in block[1:] if not re.match(r"^\[exit \d+\]$", l))
    try:
        return json.loads(body)
    except ValueError:
        return None
db, yb = blocks(derived), blocks(yi_text)
# Line by line (review M2): the same blocks, the same number of lines in each block, and every line
# equal once runs of spaces inside it are collapsed to one (help pads its columns) and trailing
# spaces dropped. A line joined, split, added or lost is a difference.
norm_line = lambda l: re.sub(r"[ \t]+", " ", l).rstrip()
exit_lines = lambda b: [l for l in b if re.match(r"^\[exit \d+\]$", l)]
json_blocks = compared = 0
diffs = []
if len(db) != len(yb):
    diffs.append("the English transcript has %d command blocks, the Yiddish one %d" % (len(db), len(yb)))
for k, (x, y) in enumerate(zip(db, yb)):
    xs, ys = [norm_line(l) for l in x], [norm_line(l) for l in y]
    if xs == ys:
        compared += len(ys)
        continue
    if x[:1] and y[:1] and xs[0] == ys[0] and json_value(x) is not None and json_value(x) == json_value(y) \
            and exit_lines(x) == exit_lines(y):
        json_blocks += 1
        continue
    if len(xs) != len(ys):
        diffs.append("block %r: %d lines in English (derived names replaced), %d in Yiddish" % (ys[0][:60] if ys else "", len(xs), len(ys)))
    for i, (lx, ly) in enumerate(zip(xs, ys)):
        if lx != ly:
            diffs.append("block %r, line %d: English %r | Yiddish %r" % (ys[0][:60], i + 1, lx, ly))
            break
if json_blocks:
    say("%d blocks of JSON output are equal as JSON values (their keys sort differently)" % json_blocks)
if diffs:
    for d in diffs[:10]:
        say("  differs: " + d)
    say("the Yiddish transcript differs from the English one in %d places that are not derived names; first: %s" % (len(diffs), diffs[0]))
    sys.exit(1)
say("the Yiddish transcript equals the English one line by line with the %d derived names replaced (%d lines compared)" % (len(names), compared))
