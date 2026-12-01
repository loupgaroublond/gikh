# W09.0's work list: the per-file type-check errors of an app's Mode C, grouped by the causes of
# name: W09.0's work list: per-file type-check errors grouped by the causes P1-P13
# docs/w09-test-plan.md §0 (each one an item P1–P13 of §1.1). Informative only: W09.0 passes on
# 0 errors whatever the grouping says. The rules read the error message and the Mode A line the
# error is on (Mode A, B and C keep line numbers, §0).
#
#   python3 -I classify.py <app> <errors.txt from tcpf.sh> <Mode A Sources dir>
#
# Prints one line per error "<cause>\t<file>:<line>\t<message>\t<Mode A line>", then a summary.
import collections, os, re, sys

app, errors_path, mode_a = sys.argv[1:4]

RULES = [
    ("P13 the type checker gave up", lambda m, a: "unable to type-check" in m),
    ("P8 implicit names (error, newValue, oldValue)", lambda m, a: re.search(r"cannot find '(טעות|נײַ־ווערט|אַלט־ווערט)'", m)),
    ("P6 variadic print", lambda m, a: re.search(r"\bprint\(", a) is not None),
    ("P6 enum-case pattern", lambda m, a: "'let' binding pattern" in m or re.search(r"case \.\w+\(let ", a)),
    ("P10 built-in attributes (@escaping)", lambda m, a: "non-escaping parameter" in m or "@escaping" in a),
    ("P9 the compiler's subscript(keyPath:)", lambda m, a: "keyPath:" in a),
    ("P11 tuple labels of framework types", lambda m, a: "of tuple type" in m or re.search(r"\\\.(offset|element)\b", a)),
    ("P3 Darwin sin(_:)", lambda m, a: re.search(r"\bsin\(", a)),
    ("P3 NSRange(_:in:)", lambda m, a: "NSRange(" in a),
    ("P4 ArgumentParser property wrappers", lambda m, a: re.search(r"@(Option|Flag|Argument)\b", a) or "wrappedValue" in m
        or (app == "cli" and re.search(r"^\s*(var|let) \w+ = ", a))),
    ("P5 overload families (ModelContainer)", lambda m, a: "ModelContainer(" in a),
    ("P7 requirement fallbacks", lambda m, a: "does not conform" in m or "required by protocol" in m
        or "AllCases.Index" in a or re.search(r"self\.id = id|\bid: ", a) or "configuration" in a),
]

def mode_a_line(stem, line):
    for name in (stem + ".swift",):
        path = os.path.join(mode_a, name)
        if os.path.exists(path):
            lines = open(path, encoding="utf-8").read().split("\n")
            if 0 < line <= len(lines):
                return lines[line - 1].strip()
    return ""

counts = collections.Counter()
for raw in open(errors_path, encoding="utf-8"):
    m = re.match(r"^(.*?)\.(?:gikh|swift):(\d+):\d+: error: (.*)$", raw.rstrip("\n"))
    if not m:
        continue
    stem, line, message = m.group(1), int(m.group(2)), m.group(3)
    a = mode_a_line(stem, line)
    cause = next((name for name, rule in RULES if rule(message, a)), "P1 missing wrapper (words or selection)")
    counts[cause] += 1
    print("%s\t%s:%d\t%s\t%s" % (cause, stem, line, message[:160], a[:120]))
for cause, n in sorted(counts.items()):
    print("%s: %d %s" % (app, n, cause))
