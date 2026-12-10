#!/usr/bin/env python3
"""Count the entries of DECISIONS.md by their attributes and write the count table.

    python3 -I tools/decisions_table.py           rewrite the table in DECISIONS.md and PROGRESS.md
    python3 -I tools/decisions_table.py --check   change nothing; exit 1 if a table is out of date

Each cell reads (N/count): count entries have that Addresses and Kind, N of them have
`Human review: true`. The count is bold; the bottom row, the sums, is in italics. The table stands between the two marker comments in each file. The script
fails on an entry that lacks an attribute or has a value outside the lists below.
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ADDRESSES = ("process", "checks", "design", "code", "examples")
KINDS = ("output", "execution", "mixed")
BEGIN, END = "<!-- decisions-table:begin -->", "<!-- decisions-table:end -->"
FILES = ("DECISIONS.md", "PROGRESS.md")


def entries(text):
    """(id, addresses, kind, reviewed) for every `## D-NNNN` entry."""
    found = []
    heads = list(re.finditer(r"^## (D-\d{4}) ", text, re.M))
    for i, head in enumerate(heads):
        body = text[head.end():heads[i + 1].start() if i + 1 < len(heads) else len(text)]
        values = {}
        for key in ("Addresses", "Kind", "Human review"):
            lines = re.findall(rf"^- \*\*{key}:\*\* (.*)$", body, re.M)
            if len(lines) != 1:
                sys.exit(f"{head.group(1)}: {len(lines)} `{key}` lines, expected 1")
            values[key] = lines[0].strip()
        if values["Addresses"] not in ADDRESSES:
            sys.exit(f"{head.group(1)}: Addresses `{values['Addresses']}` is not one of {ADDRESSES}")
        if values["Kind"] not in KINDS:
            sys.exit(f"{head.group(1)}: Kind `{values['Kind']}` is not one of {KINDS}")
        effect = re.findall(r"^- \*\*In effect:\*\* (.*)$", body, re.M)
        if len(effect) != 1 or not re.match(r"(yes$|partly \(|no \()", effect[0]):
            sys.exit(f"{head.group(1)}: expected one `In effect` line reading yes, partly (...) or no (...)")
        values["In effect"] = effect[0].split(" ")[0]
        if values["Human review"] not in ("true", "false"):
            sys.exit(f"{head.group(1)}: Human review `{values['Human review']}` is not true or false")
        found.append((head.group(1), values["Addresses"], values["Kind"], values["Human review"] == "true", values["In effect"]))
    ids = [e[0] for e in found]
    if len(ids) != len(set(ids)):
        sys.exit("a decision id occurs twice")
    return found


def table(found):
    def cell(rows, total=False):
        n, count = sum(1 for r in rows if r[3]), len(rows)
        return f"*({n}/**{count}**)*" if total else f"({n}/**{count}**)"
    lines = ["| Addresses | " + " | ".join(KINDS) + " | All |", "|---|" + "---|" * (len(KINDS) + 1)]
    for a in ADDRESSES:
        mine = [r for r in found if r[1] == a]
        lines.append(f"| {a} | " + " | ".join(cell([r for r in mine if r[2] == k]) for k in KINDS) + f" | {cell(mine)} |")
    lines.append("| *All* | " + " | ".join(cell([r for r in found if r[2] == k], total=True) for k in KINDS) + f" | {cell(found, total=True)} |")
    last = max(found, key=lambda r: r[0])[0]
    eff = {k: sum(1 for r in found if r[4] == k) for k in ("yes", "partly", "no")}
    lines += ["", f"Each cell is (reviewed by the user / entries). Counted through {last} by `tools/decisions_table.py`.",
              f"In effect: {eff['yes']} fully, {eff['partly']} partly, {eff['no']} not."]
    return "\n".join(lines)


def main():
    check = sys.argv[1:] == ["--check"]
    if sys.argv[1:] and not check:
        sys.exit(__doc__)
    found = entries((ROOT / "DECISIONS.md").read_text())
    block = f"{BEGIN}\n{table(found)}\n{END}"
    stale = []
    for name in FILES:
        path = ROOT / name
        text = path.read_text()
        if text.count(BEGIN) != 1 or text.count(END) != 1:
            sys.exit(f"{name}: expected one pair of decisions-table markers")
        new = text[:text.index(BEGIN)] + block + text[text.index(END) + len(END):]
        if new != text:
            stale.append(name)
            if not check:
                path.write_text(new)
    print(table(found))
    if stale:
        print(("out of date: " if check else "rewritten: ") + ", ".join(stale))
    return 1 if (check and stale) else 0


if __name__ == "__main__":
    sys.exit(main())
