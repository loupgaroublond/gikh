#!/usr/bin/env bash
# name: W09x.5: the English scan of the app's .gikh files
# W09x.5 (docs/w09-test-plan.md §2.2, Q4, D-0070 item 5), no GUI: the English scan.
# - latin_scan.py (an independent tokenizer) over every .gikh file of the app's source directories
#   (W09x.4's list: project.yml's non-resource sources, plus Harness/ for the viewer; not the viewer's
#   Samples/, Q16) finds no Latin letter in code or comments outside the allowed exceptions.
# - Second opinion: `gikh lexicon --scan` over the same files reports no untranslated name, and the
#   two agree: every code hit of one is a hit of the other at the same file, line and column.
# - Negative controls: the scanner must report a hit on a copy of one file with a Latin name
#   appended in code, and on a copy with a Latin word appended in a comment.
# Evidence: latin-scan.txt. Usage: check-5.sh <app>
export NO_COLOR=1  # task 0111, D-0076 (lib.sh sets it too)
W09_CHECK_NUMBER=5
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
w09_init "${1:-}"
require_converted
build_gikh
command -v xcodegen > /dev/null || fail "xcodegen is not installed (needed to read project.yml)"
xcodegen dump --spec "$EX/project.yml" --type json > "$WORK/spec.json" 2> "$WORK/spec.err" \
    || { cat "$WORK/spec.err"; fail "xcodegen cannot read Examples/$APP/project.yml"; }
python3 -I - "$WORK/spec.json" "$EX" "$APP" > "$WORK/files.txt" <<'PYTHON' || fail "cannot list the source directories"
import json, os, sys
spec, ex, app = json.load(open(sys.argv[1], encoding="utf-8")), sys.argv[2], sys.argv[3]
dirs = []
for target in spec.get("targets", {}).values():
    sources = target.get("sources", [])
    sources = [sources] if isinstance(sources, (str, dict)) else sources
    for s in sources:
        e = {"path": s} if isinstance(s, str) else s
        if e.get("buildPhase") != "resources" and e.get("type") != "folder":
            dirs.append(e["path"])
if app == "viewer":
    dirs.append("Harness")
for d in sorted(set(dirs)):
    for dp, _dn, fn in os.walk(os.path.join(ex, d)):
        for f in sorted(fn):
            if f.endswith(".gikh"):
                print(os.path.join(dp, f))
PYTHON
FILES=()
while IFS= read -r f; do FILES+=("$f"); done < "$WORK/files.txt"
[ "${#FILES[@]}" -gt 0 ] || fail "no .gikh file in Examples/$APP's source directories"
(cd "$ROOT" && "$GIKH" lexicon --keyword-table lexicon) > "$WORK/keywords.swift" 2> "$WORK/keywords.err" \
    || { cat "$WORK/keywords.err"; fail "gikh lexicon --keyword-table lexicon failed"; }
SCANNER="$W09_EXAMPLES_DIR/latin_scan.py"

# Negative controls first: a scanner that finds nothing proves nothing.
mkdir -p "$WORK/neg1" "$WORK/neg2"
cp "${FILES[0]}" "$WORK/neg1/x.gikh" && cp "${FILES[0]}" "$WORK/neg2/x.gikh"
printf '\n\xe2\x80\x8f\xe2\x81\xa7\xd7\x9c\xd7\x90\xd6\xb8\xd7\x96 englishName = 1\xe2\x81\xa9\n' >> "$WORK/neg1/x.gikh"
printf '\n\xe2\x80\x8f\xe2\x81\xa7// \xd7\x90\xd7\x99\xd7\x9f comment\xe2\x81\xa9\n' >> "$WORK/neg2/x.gikh"
python3 -I "$SCANNER" "$WORK/keywords.swift" "$WORK/neg1/x.gikh" > "$WORK/neg1.out" && fail "negative control: the scanner found no hit in a copy with the Latin name 'englishName' appended"
grep -q ': englishName$' "$WORK/neg1.out" || { cat "$WORK/neg1.out"; fail "negative control: the hit for 'englishName' is missing"; }
python3 -I "$SCANNER" "$WORK/keywords.swift" "$WORK/neg2/x.gikh" > "$WORK/neg2.out" && fail "negative control: the scanner found no hit in a copy with the Latin word 'comment' in a comment"
grep -q ': comment (comment)$' "$WORK/neg2.out" || { cat "$WORK/neg2.out"; fail "negative control: the hit for the comment word is missing"; }
echo "negative controls: a Latin name in code and a Latin word in a comment are both hits"

python3 -I "$SCANNER" "$WORK/keywords.swift" "${FILES[@]}" > "$WORK/scan.txt"
scan_status=$?
sed "s#^$EX/##" "$WORK/scan.txt" > "$EVID/latin-scan.txt"
cat "$EVID/latin-scan.txt"

# gikh lexicon --scan exits non-zero when it finds names; it failed only if it printed no summary.
"$GIKH" lexicon --scan "${FILES[@]}" > "$WORK/gikh-scan.txt" 2>&1
tail -n 1 "$WORK/gikh-scan.txt" | grep -qE '^[0-9]+ untranslated names' || { tail -n 5 "$WORK/gikh-scan.txt"; fail "gikh lexicon --scan failed (no summary line)"; }
echo "gikh lexicon --scan: $(tail -n 1 "$WORK/gikh-scan.txt")" | tee -a "$EVID/latin-scan.txt"
python3 -I - "$WORK/scan.txt" "$WORK/gikh-scan.txt" <<'PYTHON' | tee -a "$EVID/latin-scan.txt" || exit 1
import re, sys
def hits(path, comments):
    out = set()
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^(.*?):(\d+):(\d+): (\S+)( \(comment\))?$", line.rstrip("\n"))
        if m and (comments or not m.group(5)):
            out.add((m.group(1), int(m.group(2)), int(m.group(3)), m.group(4)))
    return out
mine, theirs = hits(sys.argv[1], False), hits(sys.argv[2], True)
only_mine, only_theirs = sorted(mine - theirs), sorted(theirs - mine)
for h in only_mine[:5]:
    print("only latin_scan.py: %s:%d:%d: %s" % h)
for h in only_theirs[:5]:
    print("only gikh lexicon --scan: %s:%d:%d: %s" % h)
if only_mine or only_theirs:
    print("the two scans disagree (%d hits only in latin_scan.py, %d only in gikh lexicon --scan)" % (len(only_mine), len(only_theirs)))
    sys.exit(1)
print("the two scans agree on %d code hits" % len(mine))
PYTHON
gikh_count="$(tail -n 1 "$WORK/gikh-scan.txt" | sed -n 's/^\([0-9][0-9]*\) untranslated names.*/\1/p')"
[ "$gikh_count" = "0" ] || fail "gikh lexicon --scan reports untranslated names in Examples/$APP: $(tail -n 1 "$WORK/gikh-scan.txt")"
[ "$scan_status" -eq 0 ] || fail "the English scan of Examples/$APP finds Latin letters: $(tail -n 1 "$WORK/scan.txt") (first: $(head -n 1 "$EVID/latin-scan.txt"))"
echo "evidence: $EVID/latin-scan.txt"
echo "W09$LETTER.5: no Latin letter in the code or comments of Examples/$APP's ${#FILES[@]} .gikh files; gikh lexicon --scan agrees"
