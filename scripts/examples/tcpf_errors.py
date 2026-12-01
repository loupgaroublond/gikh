# The errors of tcpf.sh's frontend jobs (docs/w09-test-plan.md §2.1; review M1).
# name: the per-file type check's error list: located errors, unlocated errors, failed or crashed jobs
#
#   python3 -I tcpf_errors.py <jobs.tsv>        (lines: exit status <TAB> primary file <TAB> job log)
#
# Prints one line per distinct error, each containing ": error: ":
# - `<file>:<line>:<col>: error: <message>` (file name only), as the compiler wrote it;
# - `<primary file>: error: <message> (no location)` for an error line with no line and column
#   (`<unknown>:0: error: …`, `error: fatal error encountered while reading from module …`);
# - `<primary file>: error: the frontend job was killed by signal N` for an exit status above 128;
# - `<primary file>: error: the frontend job exited N without an error line` for any other non-zero
#   exit with no error line of its own (D-0076's lesson: a failed job with nothing to parse fails).
# A job that exits 0 contributes only the error lines it printed.
import os, re, sys
sys.dont_write_bytecode = True

LOCATED = re.compile(r"^(.*?):(\d+):(\d+): error: (.*)$")
ANY_ERROR = re.compile(r"(^|: )(fatal )?error: (.*)$")
seen = []
def add(key):
    if key not in seen:
        seen.append(key)
for row in open(sys.argv[1], encoding="utf-8"):
    status, primary, log = row.rstrip("\n").split("\t")
    status, primary = int(status), os.path.basename(primary)
    own = 0
    for line in open(log, encoding="utf-8", errors="replace"):
        line = re.sub(r"\x1b\[[0-9;]*m", "", line.rstrip("\n"))
        m = LOCATED.match(line)
        if m:
            add("%s:%s:%s: error: %s" % (os.path.basename(m.group(1)), m.group(2), m.group(3), m.group(4)))
            own += 1
            continue
        m = ANY_ERROR.search(line)
        if m and not line.startswith(" "):
            add("%s: error: %s (no location)" % (primary, m.group(3)))
            own += 1
    if status > 128:
        add("%s: error: the frontend job was killed by signal %d" % (primary, status - 128))
    elif status != 0 and own == 0:
        add("%s: error: the frontend job exited %d without an error line" % (primary, status))
for k in seen:
    print(k)
