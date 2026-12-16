# W11 (docs/w11-plan.md §3): the logic of checks W11.1, W11.2 and W11.3.
# name: W11: fallback tasks closed with evidence; English names counted before and after; earlier checks
#
#   python3 -I w11.py tasks   <root>                 W11.1: every kind = "fallback" task is done or wontfix, with evidence
#   python3 -I w11.py compare <root> <fresh dir>     W11.2: the counts of <fresh dir>/<app>/fallbacks.tsv against the baseline,
#                                                    the recorded after reports and PROGRESS.md's W11 table
#   python3 -I w11.py earlier <root>                 W11.3: every check of W00 to W10 passes (GIKH_W11_3_LOG: read a check.sh log)
#
# What is counted (docs/w11-plan.md §1.1): an "English name in Mode C" is one row of the fallback report of
# `gikh to-hybrid Examples/<app>/Sources -o … --fallback-report …`. Check W09x.10 (scripts/examples/fallbacks.py)
# proves that the report's rows are exactly the Latin-letter tokens of Mode C outside the keyword table (except
# where a keyword's word stands as a name), string text, comments, regex and numeric literals, `#sourceLocation`
# lines, `_`, import lines and _GikhImplicitImports.swift. Counted per app and class: occurrences and distinct
# English names, as W09x.10 counts them; the column `all` sums the occurrences and counts distinct names over
# every class.
#
# The functions return lists of problems so that w11_selftest.py can run them on made-up trees. The last line
# printed always says why a check fails.
import collections, hashlib, os, re, subprocess, sys, tomllib

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
APPS = ["cli", "swiftui", "charts", "swiftdata", "viewer"]
# The SHA-256 of evidence/W11/baseline/counts.tsv as committed with the W11 plan. Pinned here because scripts/ is
# locked and evidence/ is not: a changed baseline is a lock change, reviewed, never a quiet edit.
BASELINE_SHA256 = "6da7e3e036a429ff6970290a12f5064695a54b97bc3f8907e0eb0a6b3b15cae3"


def classes(root):
    """The fallback classes, read from W09x.10's helper so the two never disagree."""
    src = open(os.path.join(root, "scripts", "examples", "fallbacks.py"), encoding="utf-8").read()
    m = re.search(r"^CLASSES = \[(.*?)\]", src, re.S | re.M)
    if not m:
        raise SystemExit("W11: cannot read CLASSES from scripts/examples/fallbacks.py")
    return re.findall(r'"([^"]+)"', m.group(1))


# ---------------------------------------------------------------------------------------------- reports

def norm_file(path):
    """A report's file column, made independent of the workspace: from `Examples/` on."""
    i = path.find("/Examples/")
    if i >= 0:
        return path[i + 1:]
    return path


def read_report(path):
    """Rows of a fallback report (file⟶line⟶column⟶class⟶task⟶english⟶yiddish); problems for bad lines."""
    rows, problems = [], []
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        line = line.rstrip("\n")
        if not line or (n == 1 and line.startswith("file\t")):
            continue
        f = line.split("\t")
        if len(f) != 7 or not f[1].isdigit() or not f[2].isdigit():
            problems.append("%s:%d is not a fallback report line: %r" % (path, n, line[:100]))
            continue
        rows.append((norm_file(f[0]), int(f[1]), int(f[2]), f[3], f[4].lstrip("#"), f[5], f[6]))
    return sorted(rows), problems


def count(rows, class_list):
    """{class: (occurrences, distinct)} plus `all`."""
    occ = collections.Counter(r[3] for r in rows)
    names = collections.defaultdict(set)
    for r in rows:
        names[r[3]].add(r[5])
    out = {c: (occ[c], len(names[c])) for c in class_list}
    out["all"] = (len(rows), len({r[5] for r in rows}))
    return out


def cell(pair):
    return "%d/%d" % pair


def render_table(before, after, class_list):
    head = "| App | When | " + " | ".join(class_list + ["all"]) + " |"
    lines = [head, "|" + "---|" * (len(class_list) + 3)]
    for app in APPS:
        for when, data in (("before", before), ("after", after)):
            if app in data:
                lines.append("| %s | %s | " % (app, when) + " | ".join(cell(data[app][c]) for c in class_list + ["all"]) + " |")
    return "\n".join(lines)


# ---------------------------------------------------------------------------------------------- baseline

def read_counts_tsv(path, class_list):
    """evidence/W11/baseline/counts.tsv: `app⟶class⟶occurrences⟶distinct`, every app and class (and `all`)."""
    data, problems = {}, []
    for n, line in enumerate(open(path, encoding="utf-8"), 1):
        line = line.rstrip("\n")
        if not line or line.startswith("#") or line.startswith("app\t"):
            continue
        f = line.split("\t")
        if len(f) != 4 or not f[2].isdigit() or not f[3].isdigit():
            problems.append("%s:%d is not app⟶class⟶occurrences⟶distinct: %r" % (path, n, line))
            continue
        data.setdefault(f[0], {})[f[1]] = (int(f[2]), int(f[3]))
    for app in APPS:
        for c in class_list + ["all"]:
            if c not in data.get(app, {}):
                problems.append("%s has no row for %s, %s" % (path, app, c))
    return data, problems


def baseline(root, class_list, pin=BASELINE_SHA256):
    """The baseline counts, checked against the pinned hash and against the recorded baseline reports."""
    problems = []
    base = os.path.join(root, "evidence", "W11", "baseline")
    path = os.path.join(base, "counts.tsv")
    if not os.path.isfile(path):
        return None, ["there is no baseline: evidence/W11/baseline/counts.tsv does not exist"]
    if pin is not None:
        got = hashlib.sha256(open(path, "rb").read()).hexdigest()
        if got != pin:
            problems.append("evidence/W11/baseline/counts.tsv has SHA-256 %s, not the %s pinned in scripts/w11/w11.py "
                            "(the baseline changed; that needs a reviewed lock change)" % (got, pin))
    data, p = read_counts_tsv(path, class_list)
    problems += p
    for app in APPS:
        rp = os.path.join(base, app, "fallbacks.tsv")
        if not os.path.isfile(rp):
            problems.append("the baseline report evidence/W11/baseline/%s/fallbacks.tsv does not exist" % app)
            continue
        rows, p = read_report(rp)
        problems += p
        got = count(rows, class_list)
        for c in class_list + ["all"]:
            if app in data and c in data[app] and data[app][c] != got[c]:
                problems.append("baseline %s, %s: counts.tsv says %s, its report counts %s" % (app, c, cell(data[app][c]), cell(got[c])))
    return data, problems


# ---------------------------------------------------------------------------------------------- W11.2

def parse_progress_table(text, class_list):
    m = re.search(r"<!-- W11-fallbacks:begin -->\n(.*?)<!-- W11-fallbacks:end -->", text, re.S)
    if not m:
        return None, ["PROGRESS.md has no <!-- W11-fallbacks:begin --> … <!-- W11-fallbacks:end --> table"]
    lines = [l for l in m.group(1).splitlines() if l.strip().startswith("|")]
    cells = lambda l: [c.strip() for c in l.strip().strip("|").split("|")]
    if len(lines) < 3:
        return None, ["the W11-fallbacks table in PROGRESS.md has no rows"]
    head = cells(lines[0])
    want = ["App", "When"] + class_list + ["all"]
    if head != want:
        return None, ["the W11-fallbacks table's header must be | %s |, it is | %s |" % (" | ".join(want), " | ".join(head))]
    table = {}
    for l in lines[2:]:
        c = cells(l)
        if len(c) != len(want):
            return None, ["a row of the W11-fallbacks table has %d cells, not %d: %s" % (len(c), len(want), l.strip())]
        table[(c[0], c[1])] = dict(zip(want[2:], c[2:]))
    return table, []


def compare(root, fresh_dir, class_list, pin=BASELINE_SHA256):
    """W11.2. Problems, and the table PROGRESS.md should hold (for the message)."""
    problems = []
    before, p = baseline(root, class_list, pin)
    problems += p
    after, fresh_rows = {}, {}
    for app in APPS:
        rp = os.path.join(fresh_dir, app, "fallbacks.tsv")
        if not os.path.isfile(rp):
            problems.append("no fresh fallback report for %s (%s)" % (app, rp))
            continue
        rows, p = read_report(rp)
        problems += p
        for r in rows:
            if r[3] not in class_list:
                problems.append("%s: unknown fallback class %r (%s:%d)" % (app, r[3], r[0], r[1]))
        fresh_rows[app] = rows
        after[app] = count(rows, class_list)
    # The recorded after reports (W11.1 reads them) must be today's.
    for app, rows in fresh_rows.items():
        rp = os.path.join(root, "evidence", "W11", "after", app, "fallbacks.tsv")
        if not os.path.isfile(rp):
            problems.append("evidence/W11/after/%s/fallbacks.tsv does not exist (record today's report there)" % app)
            continue
        rec, p = read_report(rp)
        problems += p
        if rec != rows:
            extra = sorted(set(rec) - set(rows))
            gone = sorted(set(rows) - set(rec))
            first = (extra or gone)[0] if (extra or gone) else None
            problems.append("evidence/W11/after/%s/fallbacks.tsv is stale: %d rows not in today's report, %d of today's rows missing; first: %s"
                            % (app, len(extra), len(gone), first))
    # after <= before, per app and class, occurrences and distinct names
    if before:
        for app in APPS:
            if app not in after or app not in before:
                continue
            for c in class_list + ["all"]:
                b, a = before[app].get(c, (0, 0)), after[app][c]
                if a[0] > b[0] or a[1] > b[1]:
                    problems.append("%s, %s: after %s is above before %s" % (app, c, cell(a), cell(b)))
    # PROGRESS.md
    progress = os.path.join(root, "PROGRESS.md")
    text = open(progress, encoding="utf-8").read() if os.path.isfile(progress) else ""
    table, p = parse_progress_table(text, class_list)
    problems += p
    if table is not None and before:
        for app in APPS:
            for when, data in (("before", before), ("after", after)):
                if app not in data:
                    continue
                row = table.get((app, when))
                if row is None:
                    problems.append("the W11-fallbacks table in PROGRESS.md has no row %s | %s" % (app, when))
                    continue
                for c in class_list + ["all"]:
                    if row.get(c) != cell(data[app][c]):
                        problems.append("PROGRESS.md W11-fallbacks, %s %s, %s: %r, but %s" % (app, when, c, row.get(c), cell(data[app][c])))
                        break
    expected = render_table(before or {}, after, class_list) if before else ""
    return problems, expected, after


# ---------------------------------------------------------------------------------------------- W11.1

def frontmatter(path):
    text = open(path, encoding="utf-8").read()
    m = re.match(r"\+\+\+\n(.*?)\n\+\+\+\n", text, re.S)
    if not m:
        return None
    try:
        return tomllib.loads(m.group(1))
    except tomllib.TOMLDecodeError:
        return None


def check_tasks(root):
    """W11.1. Returns (problems, notes, summary counts)."""
    problems, notes = [], []
    tasks = {}
    tdir = os.path.join(root, "tasks")
    for name in sorted(os.listdir(tdir)):
        m = re.match(r"(\d{4})-.*\.md$", name)
        if not m:
            continue
        fm = frontmatter(os.path.join(tdir, name))
        if fm is None:
            problems.append("tasks/%s has no readable frontmatter" % name)
            continue
        tasks[m.group(1)] = (name, fm)
    fallback = {i: t for i, t in tasks.items() if t[1].get("kind") == "fallback"}
    if not fallback:
        problems.append("no task has kind = \"fallback\"")
    # The fallback tasks of the baseline still exist and are still fallback tasks (none closed by deletion or re-kinding).
    listed = os.path.join(root, "evidence", "W11", "baseline", "fallback-tasks.txt")
    if not os.path.isfile(listed):
        problems.append("evidence/W11/baseline/fallback-tasks.txt (the fallback tasks at the baseline) does not exist")
    else:
        for line in open(listed, encoding="utf-8"):
            i = line.split("#")[0].strip()
            if not i:
                continue
            if i not in tasks:
                problems.append("fallback task %s of the baseline has no file tasks/%s-*.md any more" % (i, i))
            elif i not in fallback:
                problems.append("task %s was a fallback task at the baseline and now has kind = %r" % (i, tasks[i][1].get("kind")))
    # The recorded after reports.
    after_rows = []
    for app in APPS:
        rp = os.path.join(root, "evidence", "W11", "after", app, "fallbacks.tsv")
        if not os.path.isfile(rp):
            problems.append("evidence/W11/after/%s/fallbacks.tsv does not exist: no recorded Mode C report to judge a done task by" % app)
            continue
        rows, p = read_report(rp)
        problems += p
        after_rows += [(app,) + r for r in rows]
    base_rows = []
    for app in APPS:
        rp = os.path.join(root, "evidence", "W11", "baseline", app, "fallbacks.tsv")
        if os.path.isfile(rp):
            base_rows += read_report(rp)[0]
    dict5 = os.path.join(root, "bibliotek", "macros-and-selectors.yaml")
    dict5_tasks = set(re.findall(r'task: "(\d{4})"', open(dict5, encoding="utf-8").read())) if os.path.isfile(dict5) else set()
    dpath = os.path.join(root, "DECISIONS.md")
    decisions = set(re.findall(r"^## (D-\d{4})\b", open(dpath, encoding="utf-8").read(), re.M)) if os.path.isfile(dpath) else set()

    done = wontfix = 0
    for i, (name, fm) in sorted(fallback.items()):
        status = fm.get("status")
        evidence = [e for e in fm.get("evidence", []) if isinstance(e, str)]
        missing = [e for e in evidence if not os.path.isfile(os.path.join(root, e))]
        for e in missing:
            problems.append("task %s: evidence %s does not exist" % (i, e))
        present = [e for e in evidence if e not in missing]
        w11 = [e for e in present if e.startswith("evidence/W11/")]
        if status == "done":
            own = [e for e in w11 if os.path.basename(e).startswith(i + "-")]
            if not own:
                problems.append("task %s is done but its evidence names no file evidence/W11/…/%s-* showing Mode C without the fallback" % (i, i))
            rows = [r for r in after_rows if r[5] == i]
            if rows:
                r = rows[0]
                problems.append("task %s is done but the recorded Mode C reports still have %d rows of it; first: %s %s:%d %s"
                                % (i, len(rows), r[0], r[1], r[2], r[6]))
            if i in dict5_tasks:
                problems.append("task %s is done but dictionary 5 (bibliotek/macros-and-selectors.yaml) still names it for a name it writes in English" % i)
            if not any(r[4] == i for r in base_rows):
                notes.append("task %s is done and had no use in the five apps at the baseline: judged by its evidence only (%s)" % (i, ", ".join(own) or "none"))
            done += 1
        elif status == "wontfix":
            if not str(fm.get("closed_reason", "")).strip():
                problems.append("task %s is wontfix with an empty closed_reason" % i)
            repros = [e for e in w11 if e.endswith((".swift", ".gikh"))]
            outs = [e for e in w11 if e.endswith((".txt", ".log"))]
            if not repros:
                problems.append("task %s is wontfix but its evidence names no reproducer (a .swift or .gikh file under evidence/W11/)" % i)
            if not outs:
                problems.append("task %s is wontfix but its evidence names no compiler output (a .txt or .log file under evidence/W11/)" % i)
            compiled, behaved = False, False
            for o in outs:
                text = open(os.path.join(root, o), encoding="utf-8", errors="replace").read()
                cmds = [l for l in text.splitlines() if l.startswith("$ ")]
                for rp in repros:
                    b = os.path.basename(rp)
                    if not any("swiftc" in c and b in c for c in cmds):
                        continue
                    if re.search(r"(^|[/\s])" + re.escape(b) + r":\d+:\d+: error: ", text, re.M):
                        compiled = True
                    elif re.search(r"^DIFFERENT: \S", text, re.M):
                        behaved = True
            if repros and outs and not compiled:
                if behaved:
                    refs = re.findall(r"\bD-\d{4}\b", str(fm.get("closed_reason", "")))
                    if not any(r in decisions for r in refs):
                        problems.append("task %s is wontfix on a behaviour proof (DIFFERENT:) without a compiler error; its closed_reason must cite the D-entry that accepts such a proof (DECISIONS.md)" % i)
                else:
                    problems.append("task %s is wontfix but no evidence output holds `$ …swiftc… <reproducer>` and `<reproducer>:<line>:<col>: error: …` "
                                    "(or a `DIFFERENT:` line under a cited decision)" % i)
            wontfix += 1
        else:
            problems.append("fallback task %s (%s) is %r, neither done nor wontfix" % (i, name, status))
    return problems, notes, (len(fallback), done, wontfix)


# ---------------------------------------------------------------------------------------------- W11.3

def earlier_ids(root):
    out = []
    for name in sorted(os.listdir(os.path.join(root, "scripts", "checks"))):
        m = re.match(r"(W(\d\d)[a-z]?\.[0-9a-z]+)\.sh$", name)
        if m and int(m.group(2)) < 11:
            out.append(m.group(1))
    return out


def classify(last_line, ok):
    if ok:
        return "PASS"
    if last_line.startswith("NOT RUN:"):
        return "NOT RUN"
    return "FAIL"


def earlier(root):
    ids = earlier_ids(root)
    results = {}
    log = os.environ.get("GIKH_W11_3_LOG", "")
    if log:
        text = open(log, encoding="utf-8").read()
        head = re.search(r"^# check\.sh \S+ commit (\S+) tree (\S+)", text, re.M)
        headc = subprocess.run(["git", "-C", root, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
        if not head:
            return ["%s is not a check.sh log (no `# check.sh … commit … tree …` line)" % log], {}
        if head.group(1) != headc or head.group(2) != "clean":
            return ["%s was written at commit %s, tree %s; HEAD is %s: run the checks again" % (log, head.group(1), head.group(2), headc)], {}
        for cid in ids:
            m = re.search(r"^(PASS|FAIL) " + re.escape(cid) + r" .*?(?: — (.*?) \(full log: .*\))?$", text, re.M)
            if not m:
                results[cid] = ("FAIL", "not in the log")
            else:
                reason = m.group(2) or ""
                results[cid] = (classify(reason, m.group(1) == "PASS"), reason)
    else:
        env = dict(os.environ, GIKH_ROOT=root, NO_COLOR="1")
        for cid in ids:
            p = subprocess.run(["bash", os.path.join(root, "scripts", "checks", cid + ".sh")], cwd=root, env=env,
                               capture_output=True, text=True, errors="replace")
            out = [l for l in (p.stdout + p.stderr).splitlines() if l.strip()]
            last = out[-1] if out else "no output"
            results[cid] = (classify(last, p.returncode == 0), last)
            print("%s %s%s" % (results[cid][0], cid, "" if p.returncode == 0 else " — " + last), flush=True)
    return [], results


# ---------------------------------------------------------------------------------------------- main

def main(argv):
    if len(argv) < 3 or argv[1] not in ("tasks", "compare", "earlier"):
        print(__doc__ or "usage: w11.py tasks|compare|earlier <root> [<fresh dir>]")
        return 2
    root = os.path.realpath(argv[2])
    if argv[1] == "tasks":
        problems, notes, (n, done, wontfix) = check_tasks(root)
        for x in notes:
            print("NOTE: " + x)
        for x in problems:
            print("PROBLEM: " + x)
        if problems:
            print("W11.1: %d problems; first: %s" % (len(problems), problems[0]))
            return 1
        print("W11.1: all %d fallback tasks are closed: %d done (no row in the recorded Mode C reports), %d wontfix (reproducer and compiler error)" % (n, done, wontfix))
        return 0
    if argv[1] == "compare":
        cl = classes(root)
        problems, expected, after = compare(root, argv[3], cl)
        for app in APPS:
            if app in after:
                print("%s after: %s" % (app, ", ".join("%s %s" % (c, cell(after[app][c])) for c in cl + ["all"] if after[app][c][0])))
        for x in problems:
            print("PROBLEM: " + x)
        if expected:
            print("The W11-fallbacks table these counts give (between <!-- W11-fallbacks:begin --> and <!-- W11-fallbacks:end --> in PROGRESS.md):")
            print(expected)
        if problems:
            print("W11.2: %d problems; first: %s" % (len(problems), problems[0]))
            return 1
        print("W11.2: no example's count of English names in Mode C rose in any class; PROGRESS.md records before and after")
        return 0
    problems, results = earlier(root)
    for x in problems:
        print("PROBLEM: " + x)
    if problems:
        print("W11.3: " + problems[0])
        return 1
    tally = collections.Counter(v[0] for v in results.values())
    failed = [k for k, v in results.items() if v[0] == "FAIL"]
    notrun = [k for k, v in results.items() if v[0] == "NOT RUN"]
    if failed:
        print("W11.3: %d of %d earlier checks fail: %s (first: %s)" % (len(failed), len(results), ", ".join(failed), results[failed[0]][1]))
        return 1
    if notrun:
        print("W11.3: every earlier check that needs no screen passes (%d); %d GUI checks NOT RUN, queued for an unlocked screen: %s"
              % (tally["PASS"], len(notrun), ", ".join(notrun)))
        return 1
    print("W11.3: all %d checks of W00 to W10 pass" % len(results))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
