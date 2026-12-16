# name: self-test of the known-differences list (known_differences.py) and of task 0184's name rules (sil_parity.py)
# Task 0184. Run:  python3 -I scripts/examples/known_differences_selftest.py
# Part 1 needs nothing but Python: a fixed report of differences (fixtures/known-differences/report.txt, in the
# format sil_parity.py prints) is checked against lists that (a) leave a differing line out, (b) hold a stale
# entry, (c) are exact, (d) list a line whose Mode C reference changed, (e) are malformed in seven ways (KEYPATH is not a listable kind); and
# against a Mode A whose lines moved (the identities hold). Task 0169: KEYPATH-AS-FUNCTION is listable only on a
# line the report marks `key paths: only converted to closures`; and in part 2 sil_parity.py marks a key path
# passed as a function and not one formed as a value. Part 2 compiles a made-up one-file app to
# canonical SIL (xcrun swiftc, as parity.sh does) and runs sil_parity.py itself: the own names of a `let` list
# and a generic parameter that differ only by translation are not differences; planted differences on such
# lines are still reported; --known lists them, or fails on them, as in part 1.
# Prints one line per case and exits 1 when any case does not come out as expected.
import os, subprocess, sys, tempfile, shutil
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
FIX = os.path.join(HERE, "fixtures")
KD = os.path.join(HERE, "known_differences.py")
failures = 0

def run(cmd):
    p = subprocess.run(cmd, capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr

def expect(name, cmd, code, needles):
    global failures
    rc, out = run(cmd)
    missing = [n for n in needles if n not in out]
    ok = rc == code and not missing
    print("%s %s (exit %d, expected %d%s)" % ("ok  " if ok else "FAIL", name, rc, code,
          "" if not missing else "; missing in the output: %s" % missing))
    if not ok:
        failures += 1
        print("    | " + "\n    | ".join(out.rstrip().split("\n")[-15:]))

# ---- part 1: the list ----------------------------------------------------------------------------
K = os.path.join(FIX, "known-differences")
def kd(report, mode_a, lst):
    return ["python3", "-I", KD, "check", os.path.join(K, report), os.path.join(K, mode_a), os.path.join(K, lst)]
expect("(c) exact list passes", kd("report.txt", "mode-a", "exact.txt"), 0,
       ["LISTED Main:5:", "LISTED Main:6:", "LISTED Main:12:", "3 listed", "every differing line is on the known-differences list"])
expect("(c) exact list passes after unrelated lines moved the listed ones", kd("report-moved.txt", "mode-a-moved", "exact.txt"), 0,
       ["NOTE the entry at Main:5 matches line 8", "LISTED Main:15:", "3 listed"])
expect("(c) an empty list passes when nothing differs", kd("report-none.txt", "mode-a", "empty.txt"), 0,
       ["0 differing lines", "every differing line is on the known-differences list"])
expect("(c) the kinds FORWARDED-AUTOCLOSURE and CGFLOAT-DOUBLE are listable", kd("report-newkinds.txt", "mode-a", "newkinds.txt"), 0,
       ["LISTED Main:3:", "LISTED Main:7:", "CGFLOAT-DOUBLE 2", "FORWARDED-AUTOCLOSURE 1"])
expect("(c) KEYPATH-AS-FUNCTION is listable on a line whose key paths are only converted to closures (task 0169)",
       kd("report-keypath.txt", "mode-a", "keypath.txt"), 0, ["LISTED Main:4:", "KEYPATH-AS-FUNCTION 2"])
expect("(e) KEYPATH-AS-FUNCTION on a line the report does not mark is refused (task 0169)",
       kd("report-keypath-value.txt", "mode-a", "keypath.txt"), 1,
       ["REFUSED Main:4:", "1 listed lines use a key path as a value"])
expect("(a) an unlisted difference fails", kd("report.txt", "mode-a", "unlisted.txt"), 1,
       ["UNLISTED Main:6:", "1 differing lines are not on the known-differences list"])
expect("(a) an empty list fails when lines differ", kd("report.txt", "mode-a", "empty.txt"), 1,
       ["UNLISTED Main:5:", "UNLISTED Main:6:", "UNLISTED Main:12:"])
expect("(b) a stale entry fails (line does not differ; line does not exist)", kd("report.txt", "mode-a", "stale.txt"), 1,
       ["STALE Main:11", "no longer differs", "STALE Main:40", "no longer exists in Mode A", "2 entries of the known-differences list are stale"])
expect("(d) a listed line whose Mode C reference changed fails", kd("report.txt", "mode-a", "changed.txt"), 1,
       ["CHANGED Main:5:", "Mode C only, not listed: #Optional.some!enumelt", "listed for Mode C, gone: #Optional.none!enumelt"])
expect("(d) a listed line whose Mode A reference changed fails", kd("report.txt", "mode-a", "changed-a.txt"), 1,
       ["CHANGED Main:12:", "Mode A only, not listed: (extension):Swift.Collection.count.getter", "listed for Mode A, gone: (extension):Swift.Collection.isEmpty.getter"])
for f, needle in [("malformed-kind.txt", "unknown kind KEYPATH"), ("malformed-reason.txt", "gives no reason"),
                  ("malformed-norefs.txt", "lists no reference"), ("malformed-field.txt", "unknown field `kinds:`"),
                  ("malformed-duplicate.txt", "name the same line"), ("malformed-at.txt", "`at:` wants"),
                  ("malformed-notext.txt", "has no `text:`")]:
    expect("(e) a malformed list fails: %s" % needle, kd("report.txt", "mode-a", f), 1, ["MALFORMED", needle])
expect("(e) a list that does not exist fails", kd("report.txt", "mode-a", "no-such-list.txt"), 1, ["MALFORMED", "cannot be read"])

# ---- part 2: sil_parity.py on a compiled made-up app ----------------------------------------------
P = os.path.join(FIX, "parity-rules")
work = tempfile.mkdtemp(prefix="gikh-0184-selftest.")
try:
    sdk = subprocess.run(["xcrun", "--sdk", "macosx", "--show-sdk-path"], capture_output=True, text=True, check=True).stdout.strip()
    def sil(src_dir, name, *extra):
        out = os.path.join(work, name + ".sil")
        cmd = ["xcrun", "swiftc", "-emit-sil", "-sdk", sdk, "-target", "arm64-apple-macosx27.0", "-swift-version", "6",
               "-module-name", "App", "-parse-as-library", "-g", "-Xllvm", "-sil-print-debuginfo", "-wmo",
               "Main.swift", "-o", out] + list(extra)
        p = subprocess.run(cmd, cwd=src_dir, capture_output=True, text=True)
        if p.returncode:
            print("FAIL cannot compile %s: %s" % (src_dir, p.stderr.strip().split("\n")[0]))
            sys.exit(1)
        return out
    a, c, cp = sil(os.path.join(P, "a"), "A"), sil(os.path.join(P, "c"), "C"), sil(os.path.join(P, "c-planted"), "Cp")
    SP = os.path.join(HERE, "sil_parity.py")
    rep = os.path.join(work, "report.txt")
    def sp(kind, c_dir, c_sil, *extra):
        return ["python3", "-I", SP, kind, os.path.join(P, "a"), a, os.path.join(P, c_dir), c_sil, rep, "1"] + list(extra)
    expect("own names of a `let` list and a generic parameter: no difference (resolution)", sp("resolution", "c", c), 0,
           ["Mode C resolves every reference as Mode A does"])
    expect("own names of a `let` list and a generic parameter: no difference (witness)", sp("witness", "c", c), 0,
           ["Mode C witnesses every requirement as Mode A does"])
    expect("planted differences on lines with such names are still reported (resolution)", sp("resolution", "c-planted", cp), 1,
           ["Main:4: differs", "Main:5: differs", "Swift.String.UTF8View.count.getter", "Swift.Int.hashValue.getter", "2 source lines resolve to other declarations"])
    expect("a planted missing conformance with a translated generic parameter is still reported (witness)", sp("witness", "c-planted", cp), 1,
           ["exists only in Mode A", "Card<Content>"])
    L = os.path.join(P, "lists")
    expect("--known, exact list of the planted lines: passes, and says so", sp("resolution", "c-planted", cp, "--known", os.path.join(L, "exact.txt")), 0,
           ["LISTED Main:4:", "LISTED Main:5:", "except 2 lines that the reviewed known-differences list names exactly"])
    expect("--known, (a) one planted line unlisted: fails", sp("resolution", "c-planted", cp, "--known", os.path.join(L, "unlisted.txt")), 1,
           ["UNLISTED Main:5:", "1 differing lines are not on the known-differences list"])
    expect("--known, (b) the planted list against the clean Mode C: every entry stale, fails", sp("resolution", "c", c, "--known", os.path.join(L, "exact.txt")), 1,
           ["STALE Main:4", "STALE Main:5", "2 entries of the known-differences list are stale"])
    expect("--known, (d) Main:5 listed with another Mode C reference: fails", sp("resolution", "c-planted", cp, "--known", os.path.join(L, "changed.txt")), 1,
           ["CHANGED Main:5:", "1 listed lines differ otherwise"])
    expect("--known, (e) malformed list: fails", sp("resolution", "c-planted", cp, "--known", os.path.join(L, "malformed.txt")), 1,
           ["MALFORMED", "the known-differences list is malformed"])
    expect("--known, an empty list and nothing differs: passes", sp("resolution", "c", c, "--known", os.path.join(L, "empty.txt")), 0,
           ["Mode C resolves every reference as Mode A does"])
    sa, sc = sil(os.path.join(P, "swap", "a"), "SA"), sil(os.path.join(P, "swap", "c"), "SC")
    expect("a Mode C that names another own member of a `let` list fails (one class, two English names)",
           ["python3", "-I", SP, "resolution", os.path.join(P, "swap", "a"), sa, os.path.join(P, "swap", "c"), sc, rep, "1"], 1,
           ["one Yiddish name stands for several English names the app declares"])
    ka, kc = sil(os.path.join(P, "keypath", "a"), "KA"), sil(os.path.join(P, "keypath", "c"), "KC")
    expect("task 0169: a key path passed as a function is marked and listable, a key path value is refused, also one an autoclosure captures or one that only one mode forms",
           ["python3", "-I", SP, "resolution", os.path.join(P, "keypath", "a"), ka, os.path.join(P, "keypath", "c"), kc, rep, "1",
            "--known", os.path.join(L, "keypath.txt")], 1,
           ["\n    key paths: only converted to closures", "LISTED Main:4:", "REFUSED Main:5:", "REFUSED Main:7:", "REFUSED Main:9:", "REFUSED Main:10:",
            "4 listed lines use a key path as a value"])
    # Review of task 0169: a key path to the library's extension member `Collection.צאָל` (a module named in Yiddish)
    # is not the standard library's `Collection.count`, even where an own member joins the two names in one class.
    lib = os.path.join(P, "libext", "lib")
    p = subprocess.run(["xcrun", "swiftc", "-sdk", sdk, "-target", "arm64-apple-macosx27.0", "-swift-version", "6",
                        "-emit-module", "-module-name", "ליב", "-parse-as-library", "L.swift",
                        "-emit-module-path", os.path.join(work, "ליב.swiftmodule")], cwd=lib, capture_output=True, text=True)
    if p.returncode:
        print("FAIL cannot compile %s: %s" % (lib, p.stderr.strip().split("\n")[0]))
        sys.exit(1)
    la, lc = sil(os.path.join(P, "libext", "a"), "LA"), sil(os.path.join(P, "libext", "c"), "LC", "-I", work)
    expect("review of 0169: a key path to the library's extension member is not the SDK's extension member of the same class",
           ["python3", "-I", SP, "resolution", os.path.join(P, "libext", "a"), la, os.path.join(P, "libext", "c"), lc, rep, "1"], 1,
           ["Main:3: differs", "Mode C only: key path getter for (extension in the library):Swift.Collection.count"])
    # Task 0227 (review, 1c): the macro-name rule of the witness comparison. `@Model` / `@״מאָדעל` at the same place of the
    # same line: the expansion buffer's name is the macro's spelling only. The library `L` declares the Yiddish macro as
    # the generator does; `libw` declares another macro of the same name (Observation's).
    M = os.path.join(P, "macro")
    def lib_module(name):
        d = os.path.join(work, name)
        os.makedirs(d)
        p = subprocess.run(["xcrun", "swiftc", "-sdk", sdk, "-target", "arm64-apple-macosx27.0", "-swift-version", "6",
                            "-emit-module", "-module-name", "L", "-parse-as-library", "L.swift",
                            "-emit-module-path", os.path.join(d, "L.swiftmodule")], cwd=os.path.join(M, name), capture_output=True, text=True)
        if p.returncode:
            print("FAIL cannot compile %s: %s" % (name, p.stderr.strip().split("\n")[0]))
            sys.exit(1)
        return d
    lib_dir, libw_dir = lib_module("lib"), lib_module("libw")
    ma = sil(os.path.join(M, "a"), "MA")
    mc = sil(os.path.join(M, "c"), "MC", "-I", lib_dir)
    ml = sil(os.path.join(M, "c-line"), "ML", "-I", lib_dir)
    mw = sil(os.path.join(M, "c-wrong"), "MW", "-I", libw_dir)
    def mp(c_dir, c_sil):
        return ["python3", "-I", SP, "witness", os.path.join(M, "a"), ma, os.path.join(M, c_dir), c_sil, rep, "1"]
    expect("task 0227: a macro written @Model in Mode A and @״מאָדעל in Mode C at the same place witnesses the same (witness)",
           mp("c", mc), 0, ["Mode C witnesses every requirement as Mode A does"])
    expect("task 0227: the recorded macro names are the aligned pair and not the unanchored tuple label",
           mp("c", mc), 0, ["macro names: ״מאָדעל→Model\n"])
    expect("task 0227: the same macro moved to another line is still a difference, both buffer names are shown (witness)",
           mp("c-line", ml), 1, ["macro @Model expansion", "macro @״מאָדעל expansion"])
    expect("task 0227: another macro of the same Yiddish name (Observation's) is still a difference (witness)",
           mp("c-wrong", mw), 1, ["exists only in Mode A"])
    expect("--known is refused by the witness comparison", sp("witness", "c", c, "--known", os.path.join(L, "empty.txt")), 2,
           ["--known is read by the resolution comparison only"])
finally:
    shutil.rmtree(work, ignore_errors=True)

if failures:
    print("%d self-test cases did not come out as expected" % failures)
    sys.exit(1)
print("every self-test case came out as expected")
