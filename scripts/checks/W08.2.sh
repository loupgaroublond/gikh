#!/usr/bin/env bash
# name: gikh lexicon --add rejects a colliding entry naming the conflict, --scan lists untranslated names in .gikh files, --suggest writes only suggested and candidates and leaves canonical.yaml byte-identical
# Plan: docs/w08-test-plan.md §3 (W08.2), spec docs/tooling.md §5. Step 1 runs the locked W08_2_ suites.
# Steps 2-5 run the real `gikh` on a scratch copy of Tests/Fixtures/W08/lexicon/ (§3.2 items 1-3) and on a
# scratch copy of the real lexicon/ (item 4): the real lexicon/, the fixtures and the sources are only read.
# GIKH_ROOT (default: the repository containing this script) names the tree to check.
set -u
export NO_COLOR=1   # compiler and test output without colour codes (task 0111)
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
FIX="$ROOT/Tests/Fixtures/W08"
LEX="$FIX/lexicon"
CANON_SHA="1657b762f503d45eb912ab502d40c1e6c0b1dfcf941f05623b3b628452f160c2"

# --- preconditions --------------------------------------------------------------------------------
for f in add/expected-added.yaml add/project/לעקסיקאן.yaml add/lexicon/canonical.yaml add/lexicon/suggested.yaml \
         add/lexicon/candidates.yaml scan/src/a.gikh scan/src/sub/b.gikh scan/src/sub/c.gikh \
         suggest/expected-suggested.yaml suggest/expected-candidates.yaml suggest/expected-output.txt \
         suggest/common-words.yaml suggest/scan.yaml suggest/lexicon/canonical.yaml \
         suggest/lexicon/suggested.yaml suggest/lexicon/candidates.yaml; do
    [ -s "$LEX/$f" ] || fail "Tests/Fixtures/W08/lexicon/$f does not exist or is empty"
done
for f in scan/manifest.yaml scan/macros-and-selectors.yaml; do
    [ -s "$FIX/$f" ] || fail "Tests/Fixtures/W08/$f does not exist or is empty"
done
[ -s "$ROOT/lexicon/canonical.yaml" ] || fail "the real lexicon/canonical.yaml does not exist"
[ -s "$ROOT/bibliotek/manifest.yaml" ] || fail "bibliotek/manifest.yaml does not exist (step 4 needs the real manifest: no bibliotek/ directory yet)"
[ -s "$ROOT/lexicon/common-words.yaml" ] || fail "lexicon/common-words.yaml does not exist (dictionary 4, TL §5.4.1, created by W08)"
fixture_sha="$(shasum -a 256 "$LEX/suggest/lexicon/canonical.yaml" | cut -d' ' -f1)"
[ "$fixture_sha" = "$CANON_SHA" ] || fail "the fixture suggest/lexicon/canonical.yaml has SHA-256 $fixture_sha, expected $CANON_SHA"

WORK="$(mktemp -d)" || fail "cannot create a temporary directory"
# Build output must not outlive the check under a lock root (Tests/, scripts/, Spikes/): remove only
# .build and .swiftpm directories this run created.
list_build_dirs() {
    local d
    for d in "$ROOT/Tests" "$ROOT/scripts" "$ROOT/Spikes"; do
        [ -d "$d" ] && find "$d" \( -name .build -o -name .swiftpm \) -type d -prune
    done | sort
    return 0
}
PRE="$(list_build_dirs)"
cleanup() {
    local d
    while IFS= read -r d; do
        [ -n "$d" ] || continue
        grep -qxF -- "$d" <<<"$PRE" || rm -rf -- "$d"
    done < <(list_build_dirs)
    rm -rf "${WORK:?}"
}
trap cleanup EXIT

real_state() { # a digest of every file of the real lexicon/ (the check must never write there)
    (cd "$ROOT/lexicon" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 shasum -a 256) | shasum -a 256 | cut -d' ' -f1
}
REAL_BEFORE="$(real_state)"

# --- 1. the locked Swift suites ---------------------------------------------------------------------
output="$(swift test --package-path "$ROOT" --filter '\.W08_2_' -Xswiftc -warnings-as-errors 2>&1)"
status=$?
echo "$output" | tail -n 40
[ "$status" -eq 0 ] || fail "the W08_2_ tests failed or crashed (swift test exit $status)"
count="$(echo "$output" | sed -n 's/.*Test run with \([0-9][0-9]*\) tests\{0,1\} .*passed.*/\1/p' | tail -n 1)"
[ -n "$count" ] || fail "could not read the test count from swift test output"
[ "$count" -gt 0 ] || fail "no W08_2_ test ran"
echo "$count W08_2_ tests ran and passed"

# --- the real tool ------------------------------------------------------------------------------------
swift build --package-path "$ROOT" --product gikh -Xswiftc -warnings-as-errors > "$WORK/gbuild.log" 2>&1 \
    || { tail -n 25 "$WORK/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the build products directory"
GIKH="$GBIN/gikh"
[ -x "$GIKH" ] || fail "the gikh executable was not built at $GIKH"

# A subcommand that is not implemented yet must give a clear one-line reason, not a vacuous pass or a crash.
for sub in --add --scan --suggest; do
    # An unknown option is a usage error (64) before anything is read or written; a bare --suggest would run on ./lexicon.
    "$GIKH" lexicon "$sub" --no-such-option > "$WORK/probe.out" 2> "$WORK/probe.err" < /dev/null
    status=$?
    if [ "$status" -ge 128 ] || grep -q -e 'unimplemented' -e 'unknown command' -e 'lexicon takes --check' "$WORK/probe.err"; then
        fail "gikh lexicon $sub is not implemented (exit $status: $(grep -v '^[[:space:]]*$' "$WORK/probe.err" | head -n 1))"
    fi
done

# --- scratch copies --------------------------------------------------------------------------------------
cp -R -p "$LEX" "$WORK/lex" || fail "cannot copy the lexicon fixtures"
LX="$WORK/lex"
# An empty dictionary 2 (the scan fixture's manifest without entries) and an empty dictionary 5.
python3 -I - "$FIX/scan/manifest.yaml" "$WORK/manifest-empty.yaml" "$WORK/manifest-upper.yaml" <<'PYTHON' || fail "cannot derive the empty manifest from Tests/Fixtures/W08/scan/manifest.yaml"
import sys
src, empty, upper = sys.argv[1:4]
lines = open(src, encoding="utf-8").read().split("\n")
head = []
for line in lines:
    if line.startswith("entries:"):
        break
    head.append(line)
else:
    sys.exit(1)
open(empty, "w", encoding="utf-8", newline="").write("\n".join(head) + "\nentries: []\nunwrapped: []\n")
entry = '  - {namespace: "Swift.String", english: "uppercased()", yiddish: "גרויסע־אותיות()", kind: func}\n'
open(upper, "w", encoding="utf-8", newline="").write("\n".join(head) + "\nentries:\n" + entry + "unwrapped: []\n")
PYTHON
cp "$FIX/scan/macros-and-selectors.yaml" "$WORK/macros-empty.yaml"
PROJECT_FILE="$LX/add/project/לעקסיקאן.yaml"
EXPECTED_ADDED="$LX/add/expected-added.yaml"
cp -p "$PROJECT_FILE" "$WORK/project-original.yaml"

# --- 2. --add (TL §5.2, TP §3.2 item 1) -------------------------------------------------------------------
ADD_COMMON=(--project add/project --lexicon add/lexicon --manifest "$WORK/manifest-empty.yaml" --macros "$WORK/macros-empty.yaml")
(cd "$LX" && "$GIKH" lexicon --add ReiseApp.TripStore.count צאל "${ADD_COMMON[@]}") > "$WORK/add1.out" 2> "$WORK/add1.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/add1.err"; fail "gikh lexicon --add ReiseApp.TripStore.count צאל exited $status, expected 0: $(grep -v '^[[:space:]]*$' "$WORK/add1.err" | tail -n 1)"; }
if ! cmp -s "$PROJECT_FILE" "$EXPECTED_ADDED"; then
    diff "$EXPECTED_ADDED" "$PROJECT_FILE" | head -n 20
    fail "gikh lexicon --add wrote something other than add/expected-added.yaml (byte comparison)"
fi
grep -q -F "ReiseApp.TripStore.count" "$WORK/add1.out" || fail "the success line of gikh lexicon --add does not name ReiseApp.TripStore.count: $(head -n 1 "$WORK/add1.out")"
[ "$(wc -l < "$WORK/add1.out" | tr -d ' ')" -eq 1 ] || fail "gikh lexicon --add printed more or fewer than one line on success"

# Rejections: exit 1, the exact message on standard error, and the file unchanged. Each row: the manifest,
# english, yiddish, the message after "gikh: lexicon --add: ".
rejected=0
reject() {
    local manifest="$1" english="$2" yiddish="$3" message="$4" want
    want="gikh: lexicon --add: $message"
    (cd "$LX" && "$GIKH" lexicon --add "$english" "$yiddish" --project add/project --lexicon add/lexicon \
        --manifest "$manifest" --macros "$WORK/macros-empty.yaml") > "$WORK/rej.out" 2> "$WORK/rej.err" < /dev/null
    local status=$?
    [ "$status" -eq 1 ] || { cat "$WORK/rej.err"; fail "gikh lexicon --add $english $yiddish exited $status, expected 1 (a rejected addition)"; }
    printf '%s\n' "$want" > "$WORK/rej.want"
    if ! cmp -s "$WORK/rej.err" "$WORK/rej.want"; then
        diff "$WORK/rej.want" "$WORK/rej.err" | head -n 10
        fail "gikh lexicon --add $english $yiddish printed a message other than the specified one (standard error compared byte for byte)"
    fi
    [ ! -s "$WORK/rej.out" ] || fail "gikh lexicon --add $english printed on standard output although it rejected the entry"
    cmp -s "$PROJECT_FILE" "$EXPECTED_ADDED" || fail "gikh lexicon --add $english $yiddish changed לעקסיקאן.yaml although it rejected the entry"
    rejected=$((rejected + 1))
}
LBL="add/project/לעקסיקאן.yaml"
# The collision of plan item 1: same Yiddish signature in one namespace, naming both sides.
reject "$WORK/manifest-empty.yaml" 'ReiseApp.TripStore.insert(trip:)' 'צולייגן(רייזע:)' \
    "collision in ReiseApp.TripStore: insert(trip:) = צולייגן(רייזע:) has the Yiddish signature of add(trip:) = צולייגן(רייזע:) in $LBL:9"
# The same English signature twice.
reject "$WORK/manifest-empty.yaml" 'ReiseApp.TripStore.add(trip:)' 'אריינלייגן(רייזע:)' \
    "collision in ReiseApp.TripStore: add(trip:) is already mapped to צולייגן(רייזע:) in $LBL:9"
# A collision with dictionary 2.
reject "$WORK/manifest-upper.yaml" 'Swift.String.shout()' 'גרויסע־אותיות()' \
    "collision in Swift.String: shout() = גרויסע־אותיות() has the Yiddish signature of uppercased() = גרויסע־אותיות() in ביבליאטעק (dictionary 2)"
# The other rejections of TL §5.2.2 (TP §3.1 table).
reject "$WORK/manifest-empty.yaml" 'ReiseApp.TripStore.remove(trip:)' 'אוועקנעמען(רייזע:)' \
    "אוועקנעמען(רייזע:) uses words in neither canonical nor suggested: אוועקנעמען"
reject "$WORK/manifest-empty.yaml" 'count' 'צאל' "count is not qualified: write <namespace>.<signature>"
reject "$WORK/manifest-empty.yaml" 'ReiseApp.TripStore.add(trip:)' 'צאל' "the signatures differ in shape: add(trip:) / צאל"
[ "$rejected" -eq 6 ] || fail "internal error: $rejected rejections ran, expected 6"
# The same Yiddish signature in another namespace is not a collision (TP §3.1): accepted, and only then does the file change.
(cd "$LX" && "$GIKH" lexicon --add ReiseApp.Other.add'(trip:)' 'צולייגן(רייזע:)' "${ADD_COMMON[@]}") > "$WORK/add2.out" 2> "$WORK/add2.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { cat "$WORK/add2.err"; fail "gikh lexicon --add ReiseApp.Other.add(trip:) צולייגן(רייזע:) exited $status, expected 0: the same Yiddish signature in another namespace is not a collision"; }
cmp -s "$PROJECT_FILE" "$EXPECTED_ADDED" && fail "gikh lexicon --add ReiseApp.Other.add(trip:) reported success but did not write the entry"
grep -q -F 'namespace: ReiseApp.Other' "$PROJECT_FILE" || fail "the accepted entry of ReiseApp.Other is not in לעקסיקאן.yaml"
# Only לעקסיקאן.yaml may differ from the fixture copy (the writes of --add go nowhere else).
python3 -I - "$LEX" "$LX" "$LBL" <<'PYTHON' || exit 1
import hashlib, os, sys
a, b, allowed = sys.argv[1:4]
def snap(root):
    out = {}
    for dp, _d, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            out[os.path.relpath(p, root)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return out
x, y = snap(a), snap(b)
changed = sorted(k for k in set(x) | set(y) if x.get(k) != y.get(k))
changed = [k for k in changed if os.path.normpath(k) != os.path.normpath(allowed)]
if changed:
    print("gikh lexicon --add changed or created files other than %s: %s" % (allowed, changed[0])); sys.exit(1)
PYTHON
echo "--add: the success wrote add/expected-added.yaml byte for byte; 6 rejections each exited 1 with the exact message and left the file unchanged; another namespace is accepted"

# --- 3. --scan (TL §5.3, TP §1.6, §3.2 item 2) ----------------------------------------------------------------
cat > "$WORK/scan-expected.txt" <<'EOF'
src/a.gikh:5:16: uppercased
src/sub/b.gikh:1:1: func
src/sub/b.gikh:1:6: main
src/sub/b.gikh:2:9: x
src/sub/b.gikh:2:13: URL
src/sub/b.gikh:2:17: fileURLWithPath
src/sub/b.gikh:3:5: print
src/sub/b.gikh:3:11: x
src/sub/b.gikh:3:13: path
src/sub/b.gikh:3:27: foo־זיצונג
10 untranslated names (9 distinct) in 2 of 3 files
EOF
(cd "$LX/scan" && "$GIKH" lexicon --scan src) > "$WORK/scan1.out" 2> "$WORK/scan1.err" < /dev/null
status=$?
[ "$status" -eq 1 ] || { head -n 5 "$WORK/scan1.err"; fail "gikh lexicon --scan src exited $status, expected 1 (names were found)"; }
if ! cmp -s "$WORK/scan1.out" "$WORK/scan-expected.txt"; then
    diff "$WORK/scan-expected.txt" "$WORK/scan1.out" | head -n 20
    fail "gikh lexicon --scan src printed something other than the output of w08-test-plan.md §1.6 (byte comparison)"
fi
(cd "$LX" && "$GIKH" lexicon --scan scan/src/sub/c.gikh) > "$WORK/scan2.out" 2> "$WORK/scan2.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/scan2.err"; fail "gikh lexicon --scan scan/src/sub/c.gikh exited $status, expected 0 (no names)"; }
printf '%s\n' "0 untranslated names (0 distinct) in 0 of 1 files" > "$WORK/scan2.want"
if ! cmp -s "$WORK/scan2.out" "$WORK/scan2.want"; then
    diff "$WORK/scan2.want" "$WORK/scan2.out" | head -n 10
    fail "gikh lexicon --scan on a file with no Latin names did not print exactly '0 untranslated names (0 distinct) in 0 of 1 files'"
fi
echo "--scan: the 10 untranslated names of the fixture, the dot directory and .swift file skipped, exit 1; a clean file exits 0"

# --- 4. --suggest on the fixture (TL §5.4, TP §3.2 item 3) -----------------------------------------------------------
SG="$LX/suggest"
canon="$SG/lexicon/canonical.yaml"
stat_of() { python3 -I -c 'import os,sys; s=os.stat(sys.argv[1]); print(s.st_mtime_ns, s.st_size, s.st_ino)' "$1"; }
sha_of() { shasum -a 256 "$1" | cut -d' ' -f1; }
[ "$(sha_of "$canon")" = "$CANON_SHA" ] || fail "the scratch canonical.yaml does not have SHA-256 $CANON_SHA before --suggest"
canon_stat="$(stat_of "$canon")"
common_before="$(sha_of "$SG/common-words.yaml")"
scanyaml_before="$(sha_of "$SG/scan.yaml")"
(cd "$LX" && "$GIKH" lexicon --suggest --from-scan suggest/scan.yaml --lexicon suggest/lexicon \
    --common-words suggest/common-words.yaml) > "$WORK/sg1.out" 2> "$WORK/sg1.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/sg1.err"; fail "gikh lexicon --suggest exited $status, expected 0: $(grep -v '^[[:space:]]*$' "$WORK/sg1.err" | tail -n 1)"; }
if ! cmp -s "$WORK/sg1.out" "$SG/expected-output.txt"; then
    diff "$SG/expected-output.txt" "$WORK/sg1.out" | head -n 20
    fail "gikh lexicon --suggest printed something other than suggest/expected-output.txt (byte comparison)"
fi
if ! cmp -s "$SG/lexicon/suggested.yaml" "$SG/expected-suggested.yaml"; then
    diff "$SG/expected-suggested.yaml" "$SG/lexicon/suggested.yaml" | head -n 20
    fail "suggested.yaml after --suggest is not suggest/expected-suggested.yaml (byte comparison)"
fi
if ! cmp -s "$SG/lexicon/candidates.yaml" "$SG/expected-candidates.yaml"; then
    diff "$SG/expected-candidates.yaml" "$SG/lexicon/candidates.yaml" | head -n 20
    fail "candidates.yaml after --suggest is not suggest/expected-candidates.yaml (byte comparison)"
fi
[ "$(sha_of "$canon")" = "$CANON_SHA" ] || fail "gikh lexicon --suggest CHANGED canonical.yaml: its SHA-256 is $(sha_of "$canon"), not $CANON_SHA"
[ "$(stat_of "$canon")" = "$canon_stat" ] || fail "gikh lexicon --suggest touched canonical.yaml (its modification time, size or inode changed)"
[ "$(sha_of "$SG/common-words.yaml")" = "$common_before" ] || fail "gikh lexicon --suggest changed common-words.yaml (dictionary 4 is read only)"
[ "$(sha_of "$SG/scan.yaml")" = "$scanyaml_before" ] || fail "gikh lexicon --suggest changed the scan YAML it reads"
# The second run: every word is known now (or has no proposal) and nothing changes.
tiers_before="$(cat "$SG/lexicon/canonical.yaml" "$SG/lexicon/suggested.yaml" "$SG/lexicon/candidates.yaml" | shasum -a 256 | cut -d' ' -f1)"
(cd "$LX" && "$GIKH" lexicon --suggest --from-scan suggest/scan.yaml --lexicon suggest/lexicon \
    --common-words suggest/common-words.yaml) > "$WORK/sg2.out" 2> "$WORK/sg2.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/sg2.err"; fail "the second gikh lexicon --suggest exited $status, expected 0"; }
printf '%s\n' "known: encode" "known: file" "known: string" "no proposal: with" "0 suggested, 0 candidates, 3 known, 1 without a proposal" > "$WORK/sg2.want"
if ! cmp -s "$WORK/sg2.out" "$WORK/sg2.want"; then
    diff "$WORK/sg2.want" "$WORK/sg2.out" | head -n 20
    fail "the second gikh lexicon --suggest did not print known: encode, known: file, known: string, no proposal: with and the summary 0 suggested, 0 candidates, 3 known, 1 without a proposal"
fi
tiers_after="$(cat "$SG/lexicon/canonical.yaml" "$SG/lexicon/suggested.yaml" "$SG/lexicon/candidates.yaml" | shasum -a 256 | cut -d' ' -f1)"
[ "$tiers_before" = "$tiers_after" ] || fail "the second gikh lexicon --suggest changed a tier file although every word was known"
[ "$(sha_of "$canon")" = "$CANON_SHA" ] || fail "the second gikh lexicon --suggest changed canonical.yaml"
# Nothing else in the scratch lexicon fixtures changed under --suggest (only suggested and candidates may).
python3 -I - "$LEX/suggest" "$SG" <<'PYTHON' || exit 1
import hashlib, os, sys
a, b = sys.argv[1:3]
def snap(root):
    out = {}
    for dp, _d, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            out[os.path.relpath(p, root)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return out
x, y = snap(a), snap(b)
allowed = {os.path.join("lexicon", "suggested.yaml"), os.path.join("lexicon", "candidates.yaml")}
changed = sorted(k for k in set(x) | set(y) if x.get(k) != y.get(k) and k not in allowed)
if changed:
    print("gikh lexicon --suggest changed or created %s; it may write only suggested.yaml and candidates.yaml" % changed[0]); sys.exit(1)
PYTHON
echo "--suggest: output, suggested.yaml and candidates.yaml equal the expected files; canonical.yaml SHA-256 $CANON_SHA and mtime unchanged; the second run changes nothing"

# --- 5. --suggest on a scratch copy of the real lexicon (TP §3.2 item 4) -------------------------------------------------
cp -R -p "$ROOT/lexicon" "$WORK/reallex" || fail "cannot copy the real lexicon/"
real_canon_sha="$(sha_of "$ROOT/lexicon/canonical.yaml")"
copy_canon="$WORK/reallex/canonical.yaml"
copy_stat="$(stat_of "$copy_canon")"
[ "$(sha_of "$copy_canon")" = "$real_canon_sha" ] || fail "the scratch copy of the real canonical.yaml differs from the original"
(cd "$ROOT" && "$GIKH" lexicon --suggest --lexicon "$WORK/reallex" --common-words "$WORK/reallex/common-words.yaml") \
    > "$WORK/sgreal.out" 2> "$WORK/sgreal.err" < /dev/null
status=$?
[ "$status" -eq 0 ] || { head -n 5 "$WORK/sgreal.err"; fail "gikh lexicon --suggest on the scratch copy of the real lexicon exited $status, expected 0: $(grep -v '^[[:space:]]*$' "$WORK/sgreal.err" | tail -n 1)"; }
[ "$(sha_of "$copy_canon")" = "$real_canon_sha" ] || fail "gikh lexicon --suggest CHANGED canonical.yaml of the real-lexicon copy (SHA-256 $(sha_of "$copy_canon"), was $real_canon_sha)"
[ "$(stat_of "$copy_canon")" = "$copy_stat" ] || fail "gikh lexicon --suggest touched canonical.yaml of the real-lexicon copy (modification time, size or inode)"
[ -z "$(tail -n 1 "$WORK/sgreal.out")" ] && fail "gikh lexicon --suggest on the real lexicon printed no summary line"
tail -n 1 "$WORK/sgreal.out" | grep -q -E '^[0-9]+ suggested, [0-9]+ candidates, [0-9]+ known, [0-9]+ without a proposal$' \
    || fail "the last line of gikh lexicon --suggest on the real lexicon is not the summary '<s> suggested, <c> candidates, <k> known, <n> without a proposal': $(tail -n 1 "$WORK/sgreal.out")"
python3 -I - "$ROOT/lexicon" "$WORK/reallex" <<'PYTHON' || exit 1
import hashlib, os, sys
a, b = sys.argv[1:3]
def snap(root):
    out = {}
    for dp, _d, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            out[os.path.relpath(p, root)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return out
x, y = snap(a), snap(b)
changed = sorted(k for k in set(x) | set(y) if x.get(k) != y.get(k) and k not in ("suggested.yaml", "candidates.yaml"))
if changed:
    print("gikh lexicon --suggest on the real lexicon changed or created %s; it may write only suggested.yaml and candidates.yaml" % changed[0]); sys.exit(1)
PYTHON

# 5b. While step 5 writes nothing (the real dictionary 4 proposes nothing, or no real word is missing: review F11, step 5
# then proves only "no crash, no write"), --suggest runs again on a fresh copy of the real lexicon with two invented
# English words (from a scratch scan YAML, --from-scan) and a scratch dictionary 4 that proposes a placeholder for each:
# suggested.yaml and candidates.yaml must then really be written, and canonical.yaml must stay byte-identical and untouched.
if tail -n 1 "$WORK/sgreal.out" | grep -q '^0 suggested, '; then
    rm -rf "$WORK/reallex2"
    cp -R -p "$ROOT/lexicon" "$WORK/reallex2" || fail "cannot copy the real lexicon/"
    copy2_canon="$WORK/reallex2/canonical.yaml"
    copy2_stat="$(stat_of "$copy2_canon")"
    python3 -I - "$WORK/reallex2" "$WORK/dict4.yaml" "$WORK/dict4.words" "$WORK/scan5b.yaml" <<'PYTHON' || exit 1
import os, sys
lexdir, dict4, wordsfile, scanfile = sys.argv[1:5]
lexicon_text = "".join(open(os.path.join(lexdir, f), encoding="utf-8").read() for f in os.listdir(lexdir) if f.endswith(".yaml"))
words = ["zymurgy", "quillwort"]          # invented for the test: English words no program uses
placeholders = ["גלימבער", "גלימבערן"]   # nonsense Yiddish words, ordinary letters, proper final forms
for w in words + placeholders:
    if w in lexicon_text:
        print("the test word %s already occurs in the real lexicon: change it in W08.2.sh" % w); sys.exit(1)
open(scanfile, "w", encoding="utf-8").write(
    "format: 1\nsymbols:\n  - {namespace: Swift, english: \"zymurgy(quillwort:)\"}  # untranslated: func, uses: 1; missing-words; "
    "fallback: untranslated; words: " + ", ".join(words) + "\n")
lines = ["format: 1", "words:"]
for w, y in zip(words, placeholders):
    lines += ["  - english: %s" % w, "    proposals:", "      - yiddish: %s" % y, "        note: A W08.2 placeholder.",
              "        origin: germanic", "        register: common", "        etymology: None; a test placeholder."]
open(dict4, "w", encoding="utf-8").write("\n".join(lines) + "\n")
open(wordsfile, "w", encoding="utf-8").write("\n".join("%s %s" % p for p in zip(words, placeholders)) + "\n")
PYTHON
    if [ -s "$WORK/dict4.words" ]; then
        (cd "$ROOT" && "$GIKH" lexicon --suggest --from-scan "$WORK/scan5b.yaml" --lexicon "$WORK/reallex2" --common-words "$WORK/dict4.yaml") \
            > "$WORK/sgreal2.out" 2> "$WORK/sgreal2.err" < /dev/null
        status=$?
        [ "$status" -eq 0 ] || { head -n 5 "$WORK/sgreal2.out" "$WORK/sgreal2.err"; fail "gikh lexicon --suggest with a scratch dictionary 4 on a copy of the real lexicon exited $status, expected 0"; }
        while read -r w y; do
            grep -qxF "suggested: $w = $y (candidates: 1)" "$WORK/sgreal2.out" \
                || { head -n 10 "$WORK/sgreal2.out"; fail "gikh lexicon --suggest did not print 'suggested: $w = $y (candidates: 1)' for the scratch dictionary 4"; }
            grep -qF "$y" "$WORK/reallex2/suggested.yaml" || fail "suggested.yaml of the real-lexicon copy does not hold the proposed $y"
            grep -qF "$y" "$WORK/reallex2/candidates.yaml" || fail "candidates.yaml of the real-lexicon copy does not hold the proposed $y"
        done < "$WORK/dict4.words"
        [ "$(sha_of "$copy2_canon")" = "$real_canon_sha" ] || fail "gikh lexicon --suggest (writing suggestions) CHANGED canonical.yaml of the real-lexicon copy"
        [ "$(stat_of "$copy2_canon")" = "$copy2_stat" ] || fail "gikh lexicon --suggest (writing suggestions) touched canonical.yaml of the real-lexicon copy (modification time, size or inode)"
        python3 -I - "$ROOT/lexicon" "$WORK/reallex2" <<'PYTHON' || exit 1
import hashlib, os, sys
a, b = sys.argv[1:3]
def snap(root):
    out = {}
    for dp, _d, files in os.walk(root):
        for f in files:
            p = os.path.join(dp, f)
            out[os.path.relpath(p, root)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return out
x, y = snap(a), snap(b)
changed = sorted(k for k in set(x) | set(y) if x.get(k) != y.get(k))
if changed != ["candidates.yaml", "suggested.yaml"]:
    print("gikh lexicon --suggest with suggestions to write changed %s in the real-lexicon copy; expected exactly candidates.yaml and suggested.yaml" % changed); sys.exit(1)
PYTHON
        echo "--suggest on a copy of the real lexicon with a scratch dictionary 4: $(wc -l < "$WORK/dict4.words" | tr -d ' ') suggestion(s) written to suggested and candidates; canonical.yaml byte-identical and untouched"
    fi
fi

# --- the real lexicon/ was never written ---------------------------------------------------------------------------------
[ "$(real_state)" = "$REAL_BEFORE" ] || fail "the real lexicon/ changed while this check ran"
echo "W08.2: --add rejects 6 kinds of bad entry with the exact message and writes nothing; --scan prints the fixture's 10 names; --suggest writes only suggested and candidates and canonical.yaml stays byte-identical (fixture and a copy of the real lexicon); real lexicon/ untouched"
