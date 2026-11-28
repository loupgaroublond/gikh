#!/usr/bin/env bash
# name: declared names with a leading ״ and an internal ־ compile and run (W01.3, first sentence)
# W01.3.sh proves the ״דאטן / דאטן pair. This adds what the W02 review found
# missing: a declaration whose own name has a leading ״ and an internal ־, and
# one with an internal ־ and no ״, both used by the program that runs.
set -u
fail() { echo "$1"; exit 1; }
dir="Spikes/names"
python3 -I - "$dir/Sources/פרוב" <<'PYTHON' || fail "no פרוב source declares both a ״…־… name and a …־… name and uses them"
import pathlib, re, sys
text = "\n".join(p.read_text(encoding="utf-8") for p in sorted(pathlib.Path(sys.argv[1]).rglob("*.swift")))
heb = "[\u05D0-\u05EA]+"
marked = re.search(rf"\b(?:func|struct|class|enum|let|var)\s+(\u05F4{heb}(?:\u05BE{heb})+)", text)
plain = re.search(rf"\b(?:func|let|var)\s+({heb}(?:\u05BE{heb})+)", text)
ok = bool(marked and plain and text.count(marked.group(1)) >= 2 and text.count(plain.group(1)) >= 2)
print("declared with ״ and ־:", marked.group(1) if marked else None, "| declared with ־:", plain.group(1) if plain else None)
sys.exit(0 if ok else 1)
PYTHON
swift build --package-path "$dir" -Xswiftc -warnings-as-errors >/dev/null 2>&1 || fail "swift build -Xswiftc -warnings-as-errors failed in $dir"
bin="$(swift build --package-path "$dir" --show-bin-path)/פרוב"
[ -x "$bin" ] || fail "executable פרוב not found"
[ "$("$bin")" = "$(cat "$dir/expected-output.txt")" ] || fail "the output of פרוב differs from $dir/expected-output.txt"
echo "names with ״ and ־ are declared, used, compiled and run"
