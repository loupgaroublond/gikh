#!/usr/bin/env bash
# name: starts the acceptance run of the release phase: a fresh Claude session in tmux, in a new directory outside the repository, given only the spec of the five programs and the rendered install instructions
# docs/release.md §4. The orchestrator runs this; it does not wait for the session.
#
#   scripts/release/acceptance.sh [<run-dir>]       default: ~/gikh-acceptance-<YYYYmmdd-HHMMSS>
#
# Makes <run-dir>/release (local-release.sh: the tagged package repository, the tarball, the tap)
# and <run-dir>/work, the session's working directory, holding exactly SPEC.md
# (docs/release-acceptance-spec.md) and INSTALL.md (docs/install.md rendered for the local
# release). Starts `claude` in the detached tmux session gikh-acceptance with a fixed prompt and a
# fixed session id, logs the pane to <run-dir>/tmux.log, and writes <run-dir>/run.env.
# The session installs gikh with brew from the tap gikh-local/gikh: that is the run's own install,
# and collect-acceptance.sh --cleanup removes it afterwards. Collect and run WR.6 BEFORE --cleanup:
# collecting reads the live Homebrew install, so a rejected collection can be redone only while it is there.
#   GIKH_ACCEPTANCE_CLAUDE_FLAGS   flags for claude (default: --safe-mode --permission-mode auto)
#   GIKH_ACCEPTANCE_MODEL          --model for the session (default: claude's default)
set -euo pipefail
fail() { echo "acceptance.sh: $1" >&2; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)"
RUN="${1:-$HOME/gikh-acceptance-$(date +%Y%m%d-%H%M%S)}"
SESSION="gikh-acceptance"
TAP="gikh-local/gikh"
export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ANALYTICS=1
for tool in tmux claude brew xcodegen jj uuidgen; do command -v "$tool" > /dev/null || fail "$tool is not installed"; done
tmux has-session -t "$SESSION" 2> /dev/null && fail "a tmux session $SESSION already exists"
brew list --formula gikh > /dev/null 2>&1 && fail "a formula named gikh is already installed; the run must install it itself (brew uninstall gikh)"
brew tap | grep -qx "$TAP" && fail "the tap $TAP exists; run brew untap $TAP first"
[ -e "$RUN" ] && fail "$RUN already exists"
mkdir -p "$RUN"
RUN="$(cd "$RUN" && pwd -P)"
case "$RUN/" in "$ROOT/"*) fail "the run directory must be outside the repository" ;; esac

bash "$ROOT/scripts/release/local-release.sh" "$RUN/release" > "$RUN/local-release.log" || fail "local-release.sh failed (see $RUN/local-release.log)"
mkdir -p "$RUN/work"
cp "$ROOT/docs/release-acceptance-spec.md" "$RUN/work/SPEC.md"
bash "$ROOT/scripts/release/render-install.sh" "$RUN/release/release.env" "$TAP" "$RUN/work/INSTALL.md"

ID="$(uuidgen | tr 'A-Z' 'a-z')"
PROMPT="You are in an empty working directory except for SPEC.md and INSTALL.md. Read both. Install the Gikh toolchain exactly as INSTALL.md says (Homebrew tap and formula for the gikh command; the Swift package by its URL in each project), then implement and build the five programs SPEC.md describes, each in its own directory here, generating every Xcode project with XcodeGen. Work only in this directory and with what INSTALL.md installs; do not search this machine for Gikh's sources or examples. Do not ask me questions: decide, and note your decisions in BUILD-LOG.md. When you stop, for whatever reason, write STATUS as SPEC.md's last section says."
cat > "$RUN/run.env" <<ENV
SESSION='$SESSION'
SESSION_ID='$ID'
TAP='$TAP'
WORK='$RUN/work'
STARTED='$(date -u +%Y-%m-%dT%H:%M:%SZ)'
ENV
FLAGS="${GIKH_ACCEPTANCE_CLAUDE_FLAGS:---safe-mode --permission-mode auto}"
[ -n "${GIKH_ACCEPTANCE_MODEL:-}" ] && FLAGS="$FLAGS --model $GIKH_ACCEPTANCE_MODEL"
printf '%s' "$PROMPT" > "$RUN/prompt.txt"
# shellcheck disable=SC2086
tmux new-session -d -s "$SESSION" -x 200 -y 50 -c "$RUN/work" \
    "claude $FLAGS --session-id $ID --name gikh-acceptance \"\$(cat '$RUN/prompt.txt')\"; echo; echo '[claude exited]'; sleep 86400"
tmux pipe-pane -o -t "$SESSION" "cat >> '$RUN/tmux.log'"
cat <<MSG
acceptance run started
  run directory:  $RUN
  working dir:    $RUN/work   (SPEC.md, INSTALL.md)
  tmux session:   $SESSION    watch: tmux attach -t $SESSION   (detach: C-b d)
  claude session: $ID
It has finished when $RUN/work/STATUS exists (first line DONE or BLOCKED: ...), or when the pane
shows [claude exited]. Then:
  scripts/release/collect-acceptance.sh $RUN            copy the evidence into evidence/WR/acceptance/
  scripts/release/check.sh WR.6                         check it
  scripts/release/collect-acceptance.sh $RUN --cleanup  only AFTER WR.6 passes (collecting needs the install): kill the tmux session, brew uninstall gikh, untap
MSG
