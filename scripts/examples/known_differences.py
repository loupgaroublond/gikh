# name: W09x.11: the reviewed known-differences list of an app (task 0184), read and matched
# W09x.11 (docs/w09-test-plan.md §2.2) passes when every differing line is in the app's reviewed list and
# no entry of the list is stale (the user's decision of 2026-12-06, task 0184; the diagnosis report's P6).
# The list is a shortcut, not the end state: task 0185 brings every list to empty; the mechanism stays.
#
# The lists are scripts/examples/known-differences/<app>.txt, so every change to one is a lock change and
# is reviewed. Format (UTF-8; blank lines and lines starting with `#` are ignored):
#
#   at: <file stem>:<line>                 starts an entry; the line number is informational only
#   text: <the Mode A line>                the line's identity (see below)
#   occurrence: <n>                        optional; the n-th line of that file with this text (default 1)
#   A: <KIND>: <reference>                 a reference only Mode A has on the line, as the report prints it
#   C: <KIND>: <reference>                 a reference only Mode C has on the line, as the report prints it
#   reason: <text>                         why the difference cannot change behaviour; may repeat
#
# A line is identified by its file stem, the text of its Mode A line (leading and trailing white space
# dropped, inner runs of white space made one space) and, when several lines of the file have that text,
# which of them it is. Edits elsewhere in the file move the line without changing its identity; an edit of
# the line itself makes the entry stale and the line unlisted, so it is looked at again.
#
# Every entry must match its line exactly: the multiset of `A:` references must be the line's "Mode A only"
# and the `C:` references its "Mode C only", one reference per row, repeated as often as it occurs. Each
# row names its kind; only the kinds below may be listed (a new kind is a lock change of this file).
#
# The check fails on: a differing line that no entry names (UNLISTED); an entry whose line no longer
# differs or no longer exists (STALE); an entry whose line differs otherwise than it says (CHANGED); a
# list that cannot be read (MALFORMED). It prints every one of them.
#
#   python3 -I known_differences.py check <report> <Mode A dir> <list>
# reads the differences from a report written by sil_parity.py (`<stem>:<line>: differs` blocks) and
# prints the result; exit 0 when every difference is listed and nothing is stale.
import collections, os, re, sys

# The kinds of evidence/W09/0147-0153-diagnosis-report.md §4 that may stay on a list (task 0184): the
# inlining artefacts, WITNESS-DISPATCH, and STATIC-ON-CONCRETE (none is left after task 0157); and, by the
# orchestrator's rulings on task 0184 (evidence/W09/0184-report.md §3), FORWARDED-AUTOCLOSURE and
# CGFLOAT-DOUBLE. KEYPATH is not listable: another key path can change behaviour (task 0169). By the
# orchestrator's ruling on task 0169 (evidence/W09/0169-report.md), KEYPATH-AS-FUNCTION is: a key-path
# LITERAL written directly as the argument of a function-typed parameter, which the compiler converts to a
# closure, so that no KeyPath value exists whose identity could be observed. A key path formed as a value
# (stored, passed to a `KeyPath<…>` parameter, compared, hashed, used by an identity API) stays unlisted.
# The check does not rest on review alone: an entry with a KEYPATH-AS-FUNCTION row is REFUSED unless
# sil_parity.py found that every `keypath` instruction on the line, in both modes, is used only by
# reference counting and the closure conversion (the report says `key paths: only converted to closures`).
KINDS = {
    "OPTIONAL": "a wrapper with an Optional parameter or result wraps, tests or unwraps a value the original passes as it is",
    "BRIDGE": "a wrapper parameter typed Any is bridged with _bridgeAnythingToObjectiveC",
    "AUTO-LOC": "code the compiler generates at `loc *` in Mode A comes out of an inlined wrapper with a plain location in Mode C",
    "LINE": "a reference made for an argument belongs to the argument's line in one mode and to the call's in the other",
    "OBJC-INIT": "an imported allocating initialiser in Mode A is the allocation plus the same Objective-C initialiser in Mode C",
    "WITNESS-DISPATCH": "a protocol-level wrapper on a concrete type reaches the type's witness instead of the default Mode A binds to",
    "STATIC-ON-CONCRETE": "a static of a constrained protocol extension reached on the concrete type",
    "FORWARDED-AUTOCLOSURE": "a wrapper forwards its @autoclosure argument to the original's @autoclosure parameter through a closure of its own",
    "CGFLOAT-DOUBLE": "a CGFloat argument reaches the original through a wrapper taking Double (CGFloat.NativeType is Double)",
    "KEYPATH-AS-FUNCTION": "a key-path literal passed as a function is the wrapper property's key path; it only becomes a closure, so its identity is never observed",
    # D-0179 item 6 (task 0214): a SwiftData model's persisted property is stored under its ASCII name and the
    # Yiddish name is a computed forwarder on the same line, whose accessors call the stored property's.
    "FORWARDER": "the Yiddish forwarder of a SwiftData model's persisted property, declared on the property's line, calls the ASCII stored property's getter or setter",
}

def norm_text(s):
    return " ".join(s.split())

class Entry:
    def __init__(self, where, lineno):
        self.where = where          # (stem, line) as written, informational
        self.lineno = lineno        # line of the list file
        self.text = None
        self.occurrence = 1
        self.a = collections.Counter()
        self.c = collections.Counter()
        self.kinds = collections.Counter()
        self.reason = []
    def ident(self):
        return (self.where[0], self.text, self.occurrence)
    def label(self):
        return "%s:%d" % self.where

def load(path):
    """(entries, errors). Errors make the list MALFORMED."""
    entries, errors = [], []
    try:
        lines = open(path, encoding="utf-8").read().split("\n")
    except (OSError, UnicodeDecodeError) as e:
        return [], ["%s cannot be read: %s" % (path, e)]
    cur = None
    for n, raw in enumerate(lines, 1):
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        m = re.match(r"^([a-zA-Z]+):(?: (.*))?$", line)
        if not m:
            errors.append("line %d: not `<field>: <value>`: %s" % (n, line))
            continue
        field, value = m.group(1), (m.group(2) or "").strip()
        if field == "at":
            w = re.match(r"^([^:\s]+):(\d+)$", value)
            if not w:
                errors.append("line %d: `at:` wants <file stem>:<line>, not %r" % (n, value))
                cur = None
                continue
            cur = Entry((w.group(1), int(w.group(2))), n)
            entries.append(cur)
            continue
        if cur is None:
            errors.append("line %d: `%s:` outside an entry (an entry starts with `at:`)" % (n, field))
            continue
        if field == "text":
            if cur.text is not None:
                errors.append("line %d: a second `text:` in the entry at %s" % (n, cur.label()))
            cur.text = norm_text(value)
        elif field == "occurrence":
            if not value.isdigit() or int(value) < 1:
                errors.append("line %d: `occurrence:` wants a number from 1, not %r" % (n, value))
            else:
                cur.occurrence = int(value)
        elif field in ("A", "C"):
            k = re.match(r"^([A-Z][A-Z-]*): (.+)$", value)
            if not k:
                errors.append("line %d: `%s:` wants <KIND>: <reference>, not %r" % (n, field, value))
                continue
            if k.group(1) not in KINDS:
                errors.append("line %d: unknown kind %s (listable kinds: %s)" % (n, k.group(1), ", ".join(sorted(KINDS))))
                continue
            (cur.a if field == "A" else cur.c)[k.group(2).strip()] += 1
            cur.kinds[k.group(1)] += 1
        elif field == "reason":
            if value:
                cur.reason.append(value)
        else:
            errors.append("line %d: unknown field `%s:`" % (n, field))
    seen = {}
    for e in entries:
        if not e.text:
            errors.append("the entry at %s (list line %d) has no `text:`" % (e.label(), e.lineno))
        if not e.a and not e.c:
            errors.append("the entry at %s (list line %d) lists no reference" % (e.label(), e.lineno))
        if not e.reason:
            errors.append("the entry at %s (list line %d) gives no reason" % (e.label(), e.lineno))
        if e.text:
            if e.ident() in seen:
                errors.append("the entries at list lines %d and %d name the same line" % (seen[e.ident()], e.lineno))
            seen[e.ident()] = e.lineno
    return entries, errors

def identities(path, stem):
    """{line number: (stem, text, occurrence)} for every line of a Mode A file."""
    out, count = {}, collections.Counter()
    for n, raw in enumerate(open(path, encoding="utf-8", newline="").read().split("\n"), 1):
        t = norm_text(raw.rstrip("\r"))
        count[t] += 1
        out[n] = (stem, t, count[t])
    return out

def match(entries, diffs, a_files):
    """diffs: {(stem, line): (Counter only A, Counter only C)}; a_files: {stem: Mode A path}.
    Returns (listed, unlisted, changed, stale, notes): listed and changed are [(key, entry)], unlisted
    [key], stale [entry], notes [text]."""
    ids = {}
    for stem, path in a_files.items():
        ids[stem] = identities(path, stem)
    by_ident = {e.ident(): e for e in entries if e.text}
    used = set()
    listed, unlisted, changed, notes = [], [], [], []
    for key in sorted(diffs):
        ident = ids.get(key[0], {}).get(key[1])
        e = by_ident.get(ident) if ident else None
        if e is None:
            unlisted.append(key)
            continue
        used.add(ident)
        only_a, only_c = diffs[key]
        if +only_a != +e.a or +only_c != +e.c:
            changed.append((key, e))
            continue
        listed.append((key, e))
        if e.where[1] != key[1]:
            notes.append("the entry at %s matches line %d (the line moved; its identity did not)" % (e.label(), key[1]))
    stale = [e for e in entries if e.text and e.ident() not in used]
    return listed, unlisted, changed, stale, notes

def describe(entry):
    return "%s (%s)" % (entry.label(), ", ".join(sorted(entry.kinds)))

def verdict(entries, errors, diffs, a_files, say, closure_only=None):
    """Prints the result with say(); returns the list of problems (empty: every difference is listed).
    closure_only: the lines whose key paths are only converted to closures in both modes (task 0169);
    a listed line with a KEYPATH-AS-FUNCTION row that is not among them is REFUSED."""
    problems = []
    closure_only = closure_only or set()
    if errors:
        for e in errors:
            say("MALFORMED known-differences list: %s" % e)
        problems.append("the known-differences list is malformed (%d problems; first: %s)" % (len(errors), errors[0]))
        return problems
    listed, unlisted, changed, stale, notes = match(entries, diffs, a_files)
    refused = [(key, e) for key, e in listed if e.kinds["KEYPATH-AS-FUNCTION"] and key not in closure_only]
    listed = [(key, e) for key, e in listed if (key, e) not in refused]
    for key, e in listed:
        say("LISTED %s:%d: %s" % (key[0], key[1], "; ".join(e.reason)[:200]))
    for n in notes:
        say("NOTE %s" % n)
    for key in unlisted:
        say("UNLISTED %s:%d: differs and is not on the known-differences list" % key)
    for key, e in refused:
        say("REFUSED %s:%d: listed as KEYPATH-AS-FUNCTION, but a key path on the line is used as a value (or the report does not say `key paths: only converted to closures`)" % key)
    for key, e in changed:
        only_a, only_c = diffs[key]
        say("CHANGED %s:%d: listed as %s, but differs otherwise now:" % (key[0], key[1], describe(e)))
        for r in sorted((only_a - e.a).elements()):
            say("    Mode A only, not listed: %s" % r)
        for r in sorted((e.a - only_a).elements()):
            say("    listed for Mode A, gone: %s" % r)
        for r in sorted((only_c - e.c).elements()):
            say("    Mode C only, not listed: %s" % r)
        for r in sorted((e.c - only_c).elements()):
            say("    listed for Mode C, gone: %s" % r)
    for e in stale:
        say("STALE %s: the listed line %r (occurrence %d) %s" % (describe(e), e.text, e.occurrence,
            "no longer differs" if any(e.ident() == i for f in a_files for i in identities(a_files[f], f).values()) else "no longer exists in Mode A"))
    kinds = collections.Counter()
    for _k, e in listed:
        kinds.update(e.kinds)
    say("known differences: %d differing lines, %d listed (references by kind: %s), %d unlisted, %d changed; %d stale entries"
        % (len(diffs), len(listed), ", ".join("%s %d" % kv for kv in sorted(kinds.items())) or "none",
           len(unlisted), len(changed), len(stale)))
    if unlisted:
        problems.append("%d differing lines are not on the known-differences list; first: %s:%d" % ((len(unlisted),) + unlisted[0]))
    if refused:
        problems.append("%d listed lines use a key path as a value, not only as a function; first: %s:%d" % ((len(refused),) + refused[0][0]))
    if changed:
        problems.append("%d listed lines differ otherwise than the list says; first: %s:%d" % ((len(changed),) + changed[0][0]))
    if stale:
        problems.append("%d entries of the known-differences list are stale; first: %s" % (len(stale), stale[0].label()))
    return problems

def read_closure_only(path):
    """The lines of a sil_parity.py resolution report marked `key paths: only converted to closures`."""
    out, cur = set(), None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        m = re.match(r"^(\S+):(\d+): differs$", line)
        if m:
            cur = (m.group(1), int(m.group(2)))
        elif line == "    key paths: only converted to closures" and cur is not None:
            out.add(cur)
        elif not line.startswith("    "):
            cur = None
    return out

def read_report(path):
    """The differences of a sil_parity.py resolution report: {(stem, line): (only A, only C)}."""
    diffs, cur = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        m = re.match(r"^(\S+):(\d+): differs$", line)
        if m:
            cur = (m.group(1), int(m.group(2)))
            diffs[cur] = (collections.Counter(), collections.Counter())
            continue
        m = re.match(r"^    Mode ([AC]) only: (.*)$", line)
        if m and cur is not None:
            diffs[cur][0 if m.group(1) == "A" else 1][m.group(2)] += 1
            continue
        cur = None
    return diffs

def stems(d):
    out = {}
    for dp, _dn, fn in os.walk(d):
        for f in fn:
            if f.endswith(".swift") and f != "_GikhImplicitImports.swift":
                out[os.path.splitext(f)[0]] = os.path.join(dp, f)
    return out

if __name__ == "__main__":
    sys.dont_write_bytecode = True
    if len(sys.argv) != 5 or sys.argv[1] != "check":
        print("usage: python3 -I known_differences.py check <report> <Mode A dir> <list>")
        sys.exit(2)
    entries, errors = load(sys.argv[4])
    problems = verdict(entries, errors, read_report(sys.argv[2]), stems(sys.argv[3]), print, read_closure_only(sys.argv[2]))
    if problems:
        print(problems[0])
        sys.exit(1)
    print("every differing line is on the known-differences list, and no entry is stale")
