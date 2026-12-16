#!/usr/bin/env bash
# name: every fallback task is done (no row of it left in the five apps' recorded Mode C reports, evidence of its own) or wontfix (a reproducer and the compiler error it gives)
# docs/w11-plan.md §3.1. No build, no GUI: it reads tasks/, evidence/W11/ (baseline and after), dictionary 5 and
# DECISIONS.md; W11.2 proves the recorded after reports are today's. The self-test of its logic runs first.
export NO_COLOR=1  # task 0111, D-0076
D="$(cd "$(dirname "${BASH_SOURCE[0]}")/../w11" && pwd)"
ROOT="${GIKH_ROOT:-$(cd "$D/../.." && pwd)}"
python3 -I "$D/w11_selftest.py" tasks || { echo "W11.1: the self-test of the check's own logic fails (above)"; exit 1; }
exec python3 -I "$D/w11.py" tasks "$ROOT"
