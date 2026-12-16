#!/usr/bin/env python3
"""Task 0214: runs a command in its own process group with a time limit (there is no `timeout` command here).

    python3 -I scripts/w09/t0214_run.py <seconds> <command> [<argument>...]

Standard output and standard error of the command are merged and printed. Exit status: the command's, 128 + the signal
number when it died of a signal (a SwiftData abort is 134), 124 when the limit was reached and the group was killed.
No core file is written (RLIMIT_CORE 0); a system crash report may still be written by the OS and is not read here.
"""
import os, resource, signal, subprocess, sys

def main() -> int:
    limit = float(sys.argv[1])
    resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
    child = subprocess.Popen(sys.argv[2:], start_new_session=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    try:
        output, _ = child.communicate(timeout=limit)
        status = child.returncode
    except subprocess.TimeoutExpired:
        os.killpg(child.pid, signal.SIGKILL)
        output, _ = child.communicate()
        sys.stdout.buffer.write(output)
        print(f"t0214_run: limit of {limit:g} s reached; the process group was killed")
        return 124
    # the group may hold leftovers of a command that exited
    try:
        os.killpg(child.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass
    sys.stdout.buffer.write(output)
    return 128 - status if status < 0 else status

if __name__ == "__main__":
    sys.exit(main())
