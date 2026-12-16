# W09x.9 (docs/w09-test-plan.md §2.2, Q17): screens.tsv covers SCREENS.md exactly.
# name: W09x.9's row table: screens.tsv against SCREENS.md, each row's steps and flags validated
#
#   python3 -I screens_rows.py <SCREENS.md> <screens.tsv>     (rows on stdout, problems on stderr)
#
# screens.tsv rows: number<TAB>slug<TAB>steps[<TAB>flags], flags a comma list of `same` (the screenshot
# may equal the previous one) and `sheet` (decision D-0095: the row shows one of the app's own sheets or
# confirmation dialogs, which the UI helper then allows and captures with its window; never a file
# panel). Output lines: NN<TAB>slug<TAB>steps<TAB>flags ("-" for none), sorted by number.
import re, sys
sys.dont_write_bytecode = True
md, tsv = sys.argv[1:3]
want = []
for l in open(md, encoding="utf-8"):
    m = re.match(r"^\|\s*(\d+)\s*\|", l)
    if m:
        want.append(int(m.group(1)))
if not want:
    sys.stderr.write("SCREENS.md has no numbered table rows\n"); sys.exit(1)
VERBS = {"click-row": 1, "right-click-row": 1, "click-button": 1, "key": 1, "type": 1, "drag": 2, "long-press": 2,
         "click-at": 1, "hover": 1, "wait": 1, "relaunch": 0, "manual": 1}
rows, problems = [], []
for n, l in enumerate(open(tsv, encoding="utf-8"), 1):
    l = l.rstrip("\n")
    if not l.strip() or l.startswith("#"):
        continue
    cells = l.split("\t")
    flags = set(f for f in cells[3].split(",") if f) if len(cells) == 4 else set()
    if len(cells) not in (3, 4) or not cells[0].isdigit() or not re.fullmatch(r"[a-z0-9-]+", cells[1]) \
            or not flags <= {"same", "sheet"}:
        problems.append("screens.tsv line %d is not 'number<TAB>slug<TAB>steps[<TAB>flags]', flags among same,sheet" % n); continue
    steps = [s.strip() for s in cells[2].split(" ; ") if s.strip()]
    if not steps:
        problems.append("screens.tsv line %d has no steps" % n)
    for s in steps:
        verb, _, arg = s.partition(" ")
        if verb not in VERBS:
            problems.append("screens.tsv line %d: unknown step '%s'" % (n, verb)); continue
        argc = len(arg.split(" ")) if arg else 0
        if (VERBS[verb] == 0 and argc) or (VERBS[verb] == 2 and argc != 2) or (VERBS[verb] == 1 and not arg):
            problems.append("screens.tsv line %d: '%s' needs %s" % (n, s, {0: "no argument", 1: "an argument", 2: "two arguments"}[VERBS[verb]]))
        if verb == "manual" and len(steps) != 1:
            problems.append("screens.tsv line %d: a manual row has no other steps" % n)
    rows.append((int(cells[0]), cells[1], cells[2], ",".join(sorted(flags))))
numbers = [r[0] for r in rows]
dupes = sorted({x for x in numbers if numbers.count(x) > 1})
missing, extra = sorted(set(want) - set(numbers)), sorted(set(numbers) - set(want))
if dupes:
    problems.append("screens.tsv has several rows numbered %s" % dupes)
if missing:
    problems.append("SCREENS.md rows %s have no screens.tsv row" % missing)
if extra:
    problems.append("screens.tsv rows %s are not rows of SCREENS.md" % extra)
for p in problems:
    sys.stderr.write("PROBLEM: %s\n" % p)
if problems:
    sys.stderr.write("screens.tsv does not cover SCREENS.md exactly (%d problems); first: %s\n" % (len(problems), problems[0])); sys.exit(1)
for r in sorted(rows):
    print("%02d\t%s\t%s\t%s" % (r[0], r[1], r[2], r[3] or "-"))
