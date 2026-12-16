#!/usr/bin/env python3
# name: refuses files that hold anything private: the account name, the home path, the git user's name or email, the host name, any email address outside an allow list, UUIDs (session ids), per-user temporary paths, any /Users/<x> or /home/<x> path
# docs/release.md §4.1. Used by collect-acceptance.sh (after collecting), WR.5 (the public documents
# and evidence/WR) and WR.7 (the release tree).
#
#   python3 -I scripts/release/privacy-scan.py [--root <dir>] <path>...
#
# Each <path> is a file or a directory (walked; .git and .jj are skipped). Every file is read as
# bytes and decoded as UTF-8 with replacement, so binary files are scanned too. Prints one line per
# finding, "<file>:<line>: <kind>", and never the matched text itself, so the log of a failed scan
# holds nothing private either. Exit 0: nothing found; 1: findings; 2: usage. --root makes the
# printed file names relative to <dir>. The deny list is computed when the scan runs (id -un,
# $HOME, git config, hostname); none of it is written in this file.
#
# One allowance (the owner's ruling: the license names its copyright holder, publicly): in the file
# LICENSE.md directly under --root, the git user's full name is accepted on exactly two kinds of
# line, "Copyright (c) <year> <name>" and `<n>. "Copyright Holder" means <name> and any successors
# or assigns.`. Nothing else is loosened there: any other line, any partial name, any email address,
# path or other rule, and the name in any other file (also a LICENSE.md in a subdirectory), still
# count. Without --root nothing is allowed. scripts/release/privacy-scan-selftest.sh tests this.
import os, re, socket, subprocess, sys

ALLOWED_EMAIL = re.compile(r"(?i)^[^@]+@(example\.invalid|example\.com|example\.org|anthropic\.com)$")


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def git_user_name():
    return run(["git", "config", "--global", "user.name"]) or run(["git", "config", "user.name"])


def deny_list():
    """(kind, compiled regex) pairs."""
    words = []
    account = run(["id", "-un"])
    if account:
        words.append(("the account name", account))
    home = os.path.expanduser("~")
    if home not in ("", "~", "/"):
        words.append(("the home path", home))
        real = os.path.realpath(home)
        if real != home:
            words.append(("the home path", real))
    for key, kind in (("user.email", "the git user's email"), ("user.name", "the git user's name")):
        value = git_user_name() if key == "user.name" else (run(["git", "config", "--global", key]) or run(["git", "config", key]))
        if value:
            words.append((kind, value))
            if key == "user.name":
                words += [(kind, part) for part in value.split() if len(part) >= 4]
    for host in {run(["hostname", "-s"]), socket.gethostname().split(".")[0], run(["scutil", "--get", "LocalHostName"])}:
        if len(host) >= 4 and host.lower() not in ("localhost", "local"):
            words.append(("the host name", host))
    deny = []
    for kind, w in words:
        if len(w) < 3:
            continue
        p = re.escape(w)
        # Short words only as whole words; longer ones anywhere (also inside -Users-<acct>- encodings).
        deny.append((kind, re.compile(p if len(w) >= 5 else r"(?<![A-Za-z0-9])%s(?![A-Za-z0-9])" % p, re.I)))
    deny += [
        ("a UUID (a session id?)", re.compile(r"(?i)\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b")),
        ("a per-user temporary path", re.compile(r"/tmp/claude-\d|/var/folders/[A-Za-z0-9_+-]{2}/")),
        ("a home-directory path", re.compile(r"/(?:Users|home)/[A-Za-z0-9._-]")),
        ("an encoded home path", re.compile(r"-(?:Users|home)-[A-Za-z0-9._]+-")),
    ]
    return deny


EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}")


LICENSE_FILE = "LICENSE.md"
NAME_KIND = "the git user's name"
# The two lines of the license that name the holder; "\0" stands for the holder's full name.
HOLDER_LINES = (
    re.compile(r"Copyright(?: \(c\)| ©)? \d{4}(?:-\d{4})? \0\s*"),
    re.compile(r'\d+(?:\.\d+)*\.? "Copyright Holder" means \0 and any successors or assigns\.\s*'),
)


def holder_line(line, holder):
    """True when the line is one of the license's two holder lines (and holds nothing else)."""
    if not holder or "\0" in line:
        return False
    return any(rx.fullmatch(re.sub(re.escape(holder), "\0", line, flags=re.I)) for rx in HOLDER_LINES)


def scan_text(text, deny, holder=None):
    """[(line, kind)]; holder: the full name allowed on the license's holder lines."""
    found = []
    for n, line in enumerate(text.split("\n"), 1):
        kinds = [kind for kind, rx in deny if rx.search(line)]
        if holder_line(line, holder):
            kinds = [k for k in kinds if k != NAME_KIND]
        kinds += ["an email address" for m in EMAIL.finditer(line) if not ALLOWED_EMAIL.match(m.group(0))][:1]
        for kind in dict.fromkeys(kinds):
            found.append((n, kind))
    return found


def files_under(path):
    if os.path.isfile(path):
        yield path
        return
    for a, ds, bs in os.walk(path):
        ds[:] = sorted(d for d in ds if d not in (".git", ".jj"))
        for b in sorted(bs):
            yield os.path.join(a, b)


def main(argv):
    root = None
    if len(argv) >= 2 and argv[0] == "--root":
        root, argv = argv[1], argv[2:]
    if not argv:
        print("usage: privacy-scan.py [--root <dir>] <path>...", file=sys.stderr)
        return 2
    deny = deny_list()
    holder = git_user_name()
    findings = scanned = 0
    for path in argv:
        if not os.path.exists(path):
            print("privacy-scan.py: no such path %s" % path, file=sys.stderr)
            return 2
        for f in files_under(path):
            if os.path.islink(f):
                continue
            scanned += 1
            name = os.path.relpath(f, root) if root else f
            for kind in [k for k, rx in deny if rx.search(name)]:
                print("%s: %s in the file name" % (name, kind)); findings += 1
            with open(f, "rb") as h:
                text = h.read().decode("utf-8", errors="replace")
            is_license = bool(root) and os.path.relpath(f, root) == LICENSE_FILE
            for n, kind in scan_text(text, deny, holder if is_license else None):
                print("%s:%d: %s" % (name, n, kind)); findings += 1
    if findings:
        print("privacy-scan.py: %d finding(s) in %d file(s) scanned" % (findings, scanned))
        return 1
    print("privacy-scan.py: %d file(s) scanned, nothing private found" % scanned)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
