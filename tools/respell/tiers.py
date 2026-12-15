"""A line-based reader of the lexicon tier files (no YAML library; comments and layout are kept).

An entry starts at a line `  - yiddish: <word>`; its keys follow, one per line, until a blank
line, a comment line at entry indentation, or the next entry. Lists are flow lists on one line.
"""
import re

ENTRY = re.compile(r"^(\s*)- yiddish: (.+?)\s*(#.*)?$")
KEY = re.compile(r"^(\s+)([a-z]+):(?: (.*))?$")
FLOW = re.compile(r"^\[(.*)\]\s*$")

def unquote(s):
    s = s.strip()
    if len(s) >= 2 and s[0] == s[-1] and s[0] in "\"'":
        return s[1:-1]
    return s

def flow_items(value):
    m = FLOW.match(value or "")
    if not m:
        raise ValueError("not a one-line flow list: %r" % value)
    return [unquote(x) for x in m.group(1).split(",") if x.strip()]

class Entry:
    def __init__(self, start):
        self.start = start          # index of the `- yiddish:` line
        self.keys = {}              # key -> line index
        self.end = start + 1        # one past the entry's last key line

def read(lines):
    entries, cur = [], None
    for i, line in enumerate(lines):
        m = ENTRY.match(line)
        if m:
            cur = Entry(i); cur.indent = m.group(1); cur.yiddish = unquote(m.group(2))
            entries.append(cur)
            continue
        if cur is None:
            continue
        k = KEY.match(line)
        if k and len(k.group(1)) == len(cur.indent) + 2:
            cur.keys[k.group(2)] = i; cur.end = i + 1
        elif line.strip() == "" or line.lstrip().startswith("#"):
            cur = None
        else:
            raise ValueError("line %d: cannot read %r" % (i + 1, line))
    return entries

def value(lines, entry, key):
    i = entry.keys.get(key)
    if i is None:
        return None
    return unquote(KEY.match(lines[i]).group(3) or "")

def items(lines, entry, key):
    i = entry.keys.get(key)
    if i is None:
        return []
    return flow_items(KEY.match(lines[i]).group(3))
