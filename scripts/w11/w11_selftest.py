# Self-test of the logic of W11.1 and W11.2 (scripts/w11/w11.py) on made-up trees; no build, no screen.
# name: W11 self-test: a done task without evidence, a wontfix without a compiler error and an after count above before all fail
#
#   python3 -I w11_selftest.py tasks      the W11.1 cases
#   python3 -I w11_selftest.py compare    the W11.2 cases
#   python3 -I w11_selftest.py            both
#
# Each case builds a small tree in a temporary directory (tasks/, evidence/W11/, bibliotek/, DECISIONS.md,
# PROGRESS.md), runs the function the check runs, and states whether it must pass or fail and, when it fails, a
# phrase the first matching problem must contain. The last line says how many cases held.
import os, shutil, sys, tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import w11

CL = ["requirement", "macro", "key-path"]
APPS = w11.APPS


def write(root, rel, text):
    p = os.path.join(root, rel)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", encoding="utf-8") as h:
        h.write(text)


def task(root, tid, status, evidence=(), reason="", kind="fallback"):
    ev = ", ".join('"%s"' % e for e in evidence)
    write(root, "tasks/%s-t.md" % tid, '+++\nid = "%s"\ntitle = "t"\nstatus = "%s"\nwaypoint = "W11"\nkind = "%s"\npriority = 2\n'
          'owner = ""\ndepends_on = []\ncreated = 2026-12-16T00:00:00Z\nupdated = 2026-12-16T00:00:00Z\nevidence = [%s]\n'
          'closed_reason = "%s"\n+++\n\nbody\n' % (tid, status, kind, ev, reason))


def row(app, cls, tid, english, line=1):
    return "/x/ws/Examples/%s/Sources/A.gikh\t%d\t1\t%s\t%s\t%s\tי\n" % (app, line, cls, tid, english)


def tasks_tree(root, after_rows=None, dict5="", decisions="## D-0001 — x\n"):
    """Two fallback tasks, 0001 (rows: macro State in swiftui at the baseline) and 0002 (no use)."""
    write(root, "evidence/W11/baseline/fallback-tasks.txt", "0001\n0002\n")
    for app in APPS:
        write(root, "evidence/W11/baseline/%s/fallbacks.tsv" % app, row(app, "macro", "0001", "State") if app == "swiftui" else "")
        write(root, "evidence/W11/after/%s/fallbacks.tsv" % app, (after_rows or {}).get(app, ""))
    write(root, "bibliotek/macros-and-selectors.yaml", dict5)
    write(root, "DECISIONS.md", decisions)
    write(root, "evidence/W11/0001-modec.txt", "Mode C without @State\n")
    write(root, "evidence/W11/wontfix/0002/repro.swift", "struct V: P {}\n")
    write(root, "evidence/W11/wontfix/0002/compiler.txt",
          "$ xcrun swiftc -typecheck repro.swift\nrepro.swift:1:8: error: type 'V' does not conform to protocol 'P'\n")
    write(root, "evidence/W11/wontfix/0002/silent.txt", "$ xcrun swiftc repro.swift -o r && ./r\nDIFFERENT: metadata nil, English has .unique\n")
    write(root, "evidence/W11/wontfix/0002/nothing.txt", "$ xcrun swiftc -typecheck repro.swift\n(no output)\n")
    write(root, "evidence/W11/wontfix/0002/other.txt", "$ xcrun swiftc -typecheck other.swift\nrepro.swift:1:8: error: x\n")


GOOD_DONE = ("0001", "done", ["evidence/W11/0001-modec.txt"])
GOOD_WONT = ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/compiler.txt"], "impossible")

TASK_CASES = [
    # (name, tasks [(id, status, evidence, reason, kind)], tree kwargs, must pass, phrase)
    ("a done task and a wontfix task with a reproducer and its compiler error pass", [GOOD_DONE, GOOD_WONT], {}, True, ""),
    ("a done task without evidence fails", [("0001", "done", []), GOOD_WONT], {}, False, "names no file evidence/W11/"),
    ("a done task whose evidence does not exist fails", [("0001", "done", ["evidence/W11/0001-gone.txt"]), GOOD_WONT], {}, False, "does not exist"),
    ("a done task with rows left in the recorded Mode C reports fails", [GOOD_DONE, GOOD_WONT],
     {"after_rows": {"swiftui": row("swiftui", "macro", "0001", "State")}}, False, "still have 1 rows"),
    ("a done task that dictionary 5 still names fails", [GOOD_DONE, GOOD_WONT], {"dict5": 'macros:\n  - {english: State, task: "0001"}\n'}, False, "dictionary 5"),
    ("an open fallback task fails", [("0001", "open", []), GOOD_WONT], {}, False, "neither done nor wontfix"),
    ("a wontfix without a compiler error fails", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/nothing.txt"], "impossible")],
     {}, False, "no evidence output holds"),
    ("a wontfix whose error is not from a compile of its reproducer fails", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/other.txt"], "impossible")],
     {}, False, "no evidence output holds"),
    ("a wontfix without a reproducer fails", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/compiler.txt"], "impossible")], {}, False, "no reproducer"),
    ("a wontfix with an empty closed_reason fails", [GOOD_DONE, ("0002", "wontfix", GOOD_WONT[2], "")], {}, False, "empty closed_reason"),
    ("a wontfix on a behaviour proof without a decision fails", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/silent.txt"], "silent")],
     {}, False, "must cite the D-entry"),
    ("a wontfix on a behaviour proof citing a decision that exists passes", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/silent.txt"], "silent, D-0001")],
     {}, True, ""),
    ("a behaviour proof citing a decision that does not exist fails", [GOOD_DONE, ("0002", "wontfix", ["evidence/W11/wontfix/0002/repro.swift", "evidence/W11/wontfix/0002/silent.txt"], "silent, D-0999")],
     {}, False, "must cite the D-entry"),
    ("a fallback task of the baseline that was re-kinded fails", [GOOD_DONE, ("0002", "open", [], "", "bug")], {}, False, "was a fallback task at the baseline"),
    ("a fallback task of the baseline that was deleted fails", [GOOD_DONE], {}, False, "has no file tasks/0002"),
]


def run_tasks_cases():
    ok = 0
    for name, tlist, kw, must_pass, phrase in TASK_CASES:
        root = tempfile.mkdtemp(prefix="w11-selftest-")
        try:
            tasks_tree(root, **kw)
            for t in tlist:
                task(root, *t)
            problems, _notes, _n = w11.check_tasks(root)
            good = (not problems) if must_pass else any(phrase in p for p in problems)
            print("%s: %s%s" % ("ok" if good else "WRONG", name, "" if good else " — problems: %s" % problems))
            ok += good
        finally:
            shutil.rmtree(root)
    return ok, len(TASK_CASES)


def counts_tsv(data):
    out = "# made up\napp\tclass\toccurrences\tdistinct\n"
    for app in APPS:
        for c in CL + ["all"]:
            out += "%s\t%s\t%d\t%d\n" % ((app, c) + data[app][c])
    return out


def compare_tree(root, base_rows, after_rows, recorded=None, table=True, table_after=None, counts=None):
    for app in APPS:
        write(root, "evidence/W11/baseline/%s/fallbacks.tsv" % app, base_rows.get(app, ""))
        write(root, "fresh/%s/fallbacks.tsv" % app, after_rows.get(app, ""))
        write(root, "evidence/W11/after/%s/fallbacks.tsv" % app, (recorded if recorded is not None else after_rows).get(app, ""))
    before = {a: w11.count(w11.read_report(os.path.join(root, "evidence/W11/baseline/%s/fallbacks.tsv" % a))[0], CL) for a in APPS}
    after = {a: w11.count(w11.read_report(os.path.join(root, "fresh/%s/fallbacks.tsv" % a))[0], CL) for a in APPS}
    write(root, "evidence/W11/baseline/counts.tsv", counts_tsv(counts or before))
    if table:
        t = w11.render_table(before, table_after or after, CL)
        write(root, "PROGRESS.md", "# p\n\n<!-- W11-fallbacks:begin -->\n%s\n<!-- W11-fallbacks:end -->\n" % t)
    else:
        write(root, "PROGRESS.md", "# p\n")
    return before, after


B = {"swiftui": row("swiftui", "macro", "0098", "State", 1) + row("swiftui", "macro", "0098", "State", 2) + row("swiftui", "requirement", "0092", "body", 3),
     "cli": row("cli", "key-path", "0168", "rawValue", 4)}
A_LESS = {"swiftui": row("swiftui", "requirement", "0092", "body", 3), "cli": row("cli", "key-path", "0168", "rawValue", 4)}
A_MORE = {"swiftui": B["swiftui"], "cli": row("cli", "key-path", "0168", "rawValue", 4) + row("cli", "key-path", "0168", "count", 9)}
A_NEWCLASS = {"swiftui": B["swiftui"] + row("swiftui", "selector", "0099", "terminate", 7), "cli": B["cli"]}


def stale_table(root):
    before = {a: w11.count(w11.read_report(os.path.join(root, "evidence/W11/baseline/%s/fallbacks.tsv" % a))[0], CL) for a in APPS}
    return {a: before[a] for a in APPS}   # the after rows show the before counts


COMPARE_CASES = [
    # (name, kwargs for compare_tree, must pass, phrase)
    ("after below before, table and recorded reports current: passes", dict(base_rows=B, after_rows=A_LESS), True, ""),
    ("after equal to before: passes", dict(base_rows=B, after_rows=B), True, ""),
    ("an after count above before fails", dict(base_rows=B, after_rows=A_MORE), False, "cli, key-path: after 2/2 is above before 1/1"),
    ("a class that was not in the baseline fails", dict(base_rows=B, after_rows=A_NEWCLASS), False, "unknown fallback class"),
    ("a missing PROGRESS.md table fails", dict(base_rows=B, after_rows=A_LESS, table=False), False, "has no <!-- W11-fallbacks:begin -->"),
    ("a stale PROGRESS.md table fails", dict(base_rows=B, after_rows=A_LESS, table_after="STALE"), False, "PROGRESS.md W11-fallbacks, swiftui after"),
    ("stale recorded after reports fail", dict(base_rows=B, after_rows=A_LESS, recorded=B), False, "is stale"),
    ("a baseline counts.tsv that its reports do not give fails", dict(base_rows=B, after_rows=B, counts="LOW"), False, "counts.tsv says"),
]


def run_compare_cases():
    ok = 0
    for name, kw, must_pass, phrase in COMPARE_CASES:
        root = tempfile.mkdtemp(prefix="w11-selftest-")
        try:
            kw = dict(kw)
            if kw.get("table_after") == "STALE":
                for app in APPS:   # baseline reports first, so the stale table can be computed
                    write(root, "evidence/W11/baseline/%s/fallbacks.tsv" % app, kw["base_rows"].get(app, ""))
                kw["table_after"] = stale_table(root)
            if kw.get("counts") == "LOW":
                low = {a: {c: (0, 0) for c in CL + ["all"]} for a in APPS}
                kw["counts"] = low
            compare_tree(root, **kw)
            problems, _exp, _after = w11.compare(root, os.path.join(root, "fresh"), CL, pin=None)
            good = (not problems) if must_pass else any(phrase in p for p in problems)
            print("%s: %s%s" % ("ok" if good else "WRONG", name, "" if good else " — problems: %s" % problems))
            ok += good
        finally:
            shutil.rmtree(root)
    # The pin: a baseline whose hash is not the pinned one fails.
    root = tempfile.mkdtemp(prefix="w11-selftest-")
    try:
        compare_tree(root, B, B)
        problems, _e, _a = w11.compare(root, os.path.join(root, "fresh"), CL, pin="0" * 64)
        good = any("pinned in scripts/w11/w11.py" in p for p in problems)
        print("%s: a baseline that is not the pinned one fails" % ("ok" if good else "WRONG"))
        ok += good
    finally:
        shutil.rmtree(root)
    return ok, len(COMPARE_CASES) + 1


def main(argv):
    which = argv[1] if len(argv) > 1 else "all"
    ok = total = 0
    if which in ("tasks", "all"):
        o, t = run_tasks_cases(); ok += o; total += t
    if which in ("compare", "all"):
        o, t = run_compare_cases(); ok += o; total += t
    if ok != total:
        print("W11 self-test (%s): %d of %d cases WRONG" % (which, total - ok, total))
        return 1
    print("W11 self-test (%s): all %d cases hold" % (which, total))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
