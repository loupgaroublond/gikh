#!/usr/bin/env bash
# name: no generated file exists outside .build/ after swift build, gikh compile or xcodebuild of the W04 fixtures
# Plan: docs/w04-test-plan.md §7. Snapshot (SHA-256) of every regular file under the repository,
# ignored files included, pruning .git, .jj, a top-level .worktrees and every directory named .build;
# run every fixture build from clean; snapshot again; the two must be equal.
set -u
fail() { echo "$1"; exit 1; }
ROOT="${GIKH_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
B="$ROOT/Tests/Fixtures/W04/builds"
WRAP="$B/wrapper/Sources/״פרוב־יסוד/יסוד.swift"
for f in hello-package/Package.swift hello-package/Sources/hello/main.gikh error-compile/main.gikh \
         hello-app/build.sh hello-app/Sources/main.gikh error-app/build.sh error-app/Sources/main.gikh; do
    [ -f "$B/$f" ] || fail "Tests/Fixtures/W04/builds/$f does not exist"
done
[ -f "$WRAP" ] || fail "the wrapper module source builds/wrapper/Sources/״פרוב־יסוד/יסוד.swift does not exist"
W="$(mktemp -d)" || fail "cannot create a temporary directory"
FIXB="$ROOT/Tests/Fixtures/W04/builds"
# Build output left under the fixtures (.build, and Xcode's .swiftpm) must not outlive the check:
# Tests/ is a lock root. Runs on every exit path.
cleanup_fixtures() {
    [ -d "${FIXB:?}" ] || return 0
    find "${FIXB:?}" \( -name .build -o -name .swiftpm \) -type d -prune -exec rm -rf {} + 2>/dev/null
    return 0
}
trap 'cleanup_fixtures; rm -rf "${W:?}"' EXIT

snapshot() {   # snapshot <out-file>: "<sha256> TAB <path>" per file, sorted by path
    python3 -I - "$ROOT" > "$1" <<'PYTHON'
import hashlib, os, sys
root = sys.argv[1]
rows = []
for dp, dirs, files in os.walk(root):
    dirs[:] = [d for d in dirs if d not in (".git", ".jj", ".build") and not (dp == root and d == ".worktrees")]
    for f in files:
        p = os.path.join(dp, f)
        rel = os.path.relpath(p, root)
        if os.path.islink(p):
            h = "link:" + os.readlink(p)
        else:
            try:
                h = hashlib.sha256(open(p, "rb").read()).hexdigest()
            except OSError as e:
                h = "unreadable:%s" % e.errno
        rows.append((rel, h))
rows.sort()
for rel, h in rows:
    sys.stdout.write("%s\t%s\n" % (h, rel))
PYTHON
}

# The gikh tool and the wrapper library (under .build/ or the temporary directory only).
swift build --package-path "$ROOT" --product gikh > "$W/gbuild.log" 2>&1 \
    || { tail -n 25 "$W/gbuild.log"; fail "swift build --product gikh failed in the root package"; }
GBIN="$(swift build --package-path "$ROOT" --show-bin-path 2>/dev/null)" || fail "cannot find the root build products directory"
[ -x "$GBIN/gikh" ] || fail "the gikh executable was not built at $GBIN/gikh"
mkdir -p "$W/lib" || fail "cannot create $W/lib"
xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name _פרוב_יסוד \
    -emit-module-path "$W/lib/_פרוב_יסוד.swiftmodule" "$WRAP" -o "$W/lib/lib_פרוב_יסוד.a" \
    > "$W/wrap.log" 2>&1 || { tail -n 20 "$W/wrap.log"; fail "the wrapper module _פרוב_יסוד does not build with swiftc"; }

rm -rf "${B:?}/hello-package/.build" "${B:?}/hello-app/.build" "${B:?}/error-app/.build"
snapshot "$W/before.txt" || fail "cannot snapshot the repository"
[ -s "$W/before.txt" ] || fail "the snapshot of the repository is empty"

# gikh_compile <name> <gikh-file>: working directory and TMPDIR are fresh and empty.
gikh_compile() {
    rm -rf "${W:?}/cwd" "${W:?}/tmp" "${W:?}/out"
    mkdir -p "$W/cwd" "$W/tmp" "$W/out" || return 99
    (cd "$W/cwd" && TMPDIR="$W/tmp/" "$GBIN/gikh" compile "$2" -o "$W/out/$1" \
        -- -I "$W/lib" -L "$W/lib" -l_פרוב_יסוד) > "$W/$1.log" 2>&1 < /dev/null
}

# 1. swift build of hello-package (must succeed)
swift build --package-path "$B/hello-package" > "$W/b1.log" 2>&1 \
    || { tail -n 20 "$W/b1.log"; fail "swift build of hello-package failed"; }
# 2. gikh compile of the hello (must succeed) and of error-compile (must fail)
gikh_compile hello "$B/hello-package/Sources/hello/main.gikh" \
    || { tail -n 20 "$W/hello.log"; fail "gikh compile of hello-package/Sources/hello/main.gikh failed"; }
[ -x "$W/out/hello" ] || fail "gikh compile of the hello produced no executable"
[ -z "$(ls -A "$W/cwd")" ] || { ls -A "$W/cwd"; fail "gikh compile (hello) left files in its working directory"; }
[ -z "$(ls -A "$W/tmp")" ] || { ls -A "$W/tmp"; fail "gikh compile (hello) left files in TMPDIR"; }
if gikh_compile err "$B/error-compile/main.gikh"; then
    fail "gikh compile of error-compile/main.gikh succeeded; it must fail"
fi
grep -q 'error:' "$W/err.log" || { tail -n 10 "$W/err.log"; fail "gikh compile of error-compile failed without an 'error:' line"; }
[ -z "$(ls -A "$W/cwd")" ] || { ls -A "$W/cwd"; fail "gikh compile (error) left files in its working directory"; }
[ -z "$(ls -A "$W/tmp")" ] || { ls -A "$W/tmp"; fail "gikh compile (error) left files in TMPDIR"; }
# 3. xcodebuild: hello-app (must succeed) and error-app (must fail)
bash "$B/hello-app/build.sh" > "$W/b3.log" 2>&1 < /dev/null \
    || { tail -n 20 "$W/b3.log"; fail "hello-app/build.sh failed"; }
if bash "$B/error-app/build.sh" > "$W/b4.log" 2>&1 < /dev/null; then
    fail "error-app/build.sh succeeded; it must fail"
fi
grep -q 'error:' "$W/b4.log" || { tail -n 10 "$W/b4.log"; fail "error-app/build.sh failed without an 'error:' line"; }

snapshot "$W/after.txt" || fail "cannot snapshot the repository after the builds"
if ! cmp -s "$W/before.txt" "$W/after.txt"; then
    first="$(diff "$W/before.txt" "$W/after.txt" | grep '^[<>]' | head -n 1 | cut -f2-)"
    diff "$W/before.txt" "$W/after.txt" | head -n 20
    fail "a file outside .build/ was created, changed or removed by the builds: $first"
fi
echo "all five fixture builds behaved as required and left every file outside .build/ unchanged"
