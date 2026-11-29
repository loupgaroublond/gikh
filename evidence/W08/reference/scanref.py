#!/usr/bin/env python3
"""Reference implementation of the pure parts of `gikh scan` and `gikh audit --compiled`
(docs/tooling.md sections 3 and 4). The W08 designer used it to produce the golden outputs of
docs/w08-test-plan.md; it is evidence, not part of Gikh. Python 3, standard library only.

Usage:
  scanref.py scan  <fixture dir> <out dir>   # writes expected.table.txt, expected.yaml, expected.diff
  scanref.py syntactic <fixture dir> <out dir>  # rows given in SYNTACTIC_ROWS below
  scanref.py audit <fixture dir> <out dir>   # writes expected.txt
"""
import json, os, re, sys

DECL, DEF, REF, IMPLICIT, OVERRIDE_OF = 1, 2, 4, 256, 2048

# ---------------------------------------------------------------- inputs

def load_dump(path):
    lines = open(path, encoding="utf-8").read().split("\n")
    assert lines[0] == "# index-dump 1", "bad header"
    occs = []
    for line in lines[1:]:
        if line == "":
            continue
        f = line.split("\t")
        assert len(f) == 10, line
        rels = []
        if f[9]:
            for r in f[9].split(";"):
                roles, usr = r.split(":", 1)
                rels.append((int(roles), usr))
        occs.append(dict(module=f[0], file=f[1], line=int(f[2]), col=int(f[3]), roles=int(f[4]),
                         kind=int(f[5]), subkind=int(f[6]), name=f[7], usr=f[8], rels=rels))
    return occs

def load_graphs(directory):
    table, requirements = {}, set()
    for name in sorted(n for n in os.listdir(directory) if n.endswith(".symbols.json")):
        g = json.load(open(os.path.join(directory, name), encoding="utf-8"))
        module = g["module"]["name"]
        for s in g["symbols"]:
            usr = s["identifier"]["precise"]
            ext = (s.get("swiftExtension") or {}).get("extendedModule")
            table.setdefault(usr, (module, ext, s["pathComponents"], s["kind"]["identifier"]))
        for r in g.get("relationships", []):
            if r["kind"] in ("requirementOf", "optionalRequirementOf"):
                requirements.add(r["source"])
    return table, requirements

FLOW = re.compile(r"\{([^{}]*)\}")

def flow_items(text, key):
    """Items of the block list `key:` whose items are one-line flow mappings."""
    out, on = [], False
    for line in text.split("\n"):
        if re.match(r"^[A-Za-z]", line):
            on = line.startswith(key + ":")
            continue
        if on and line.startswith("  - {"):
            body = FLOW.search(line).group(1)
            item = {}
            for m in re.finditer(r'(\w+): (\[[^\]]*\]|"[^"]*"|[^,]+)', body):
                v = m.group(2).strip()
                if v.startswith("["):
                    v = [x.strip().strip('"') for x in v[1:-1].split(",") if x.strip()]
                else:
                    v = v.strip('"')
                item[m.group(1)] = v
            out.append(item)
    return out

def load_config(path):
    groups = flow_items(open(path, encoding="utf-8").read(), "groups")
    return [(g["english"], g["modules"]) for g in groups]

def group_of(config, module):
    for english, modules in config:
        if module in modules:
            return english
    return None

def load_manifest(path):
    text = open(path, encoding="utf-8").read()
    entries = {(e["namespace"], e["english"]): e for e in flow_items(text, "entries")}
    unwrapped = {(e["namespace"], e["english"]): e for e in flow_items(text, "unwrapped")}
    tasks = {e["class"]: e["task"] for e in flow_items(text, "fallbackTasks")}
    modules = flow_items(text, "modules")
    return entries, unwrapped, tasks, modules

def load_macros(path):
    return flow_items(open(path, encoding="utf-8").read(), "macros")

def load_selection(path):
    return [(e["namespace"], e["english"]) for e in flow_items(open(path, encoding="utf-8").read(), "symbols")]

def load_lexicon_english(directory):
    """english values of canonical and suggested entries (fixture lexicons have no conflicts)."""
    words = []
    for name in ("canonical.yaml", "suggested.yaml"):
        for line in open(os.path.join(directory, name), encoding="utf-8").read().split("\n"):
            m = re.match(r"^    english: (\S+)$", line)
            if m:
                words.append(m.group(1))
    return words

# ---------------------------------------------------------------- words (lexicon-format §5.1)

def segments(part):
    runs = re.findall(r"[a-z]+|[A-Z]+|[0-9]+", part)
    segs, i = [], 0
    while i < len(runs):
        r = runs[i]
        if r[0].isdigit():
            segs.append(("digits", r)); i += 1
        elif r[0].islower():
            segs.append(("lower", r)); i += 1
        else:
            nxt = runs[i + 1] if i + 1 < len(runs) else None
            if nxt is not None and nxt[0].islower():
                if len(r) == 1:
                    segs.append(("cap", r + nxt))
                else:
                    head = r[:-1]
                    segs.append(("acronym" if len(head) >= 2 else "cap", head))
                    segs.append(("cap", r[-1] + nxt))
                i += 2
            else:
                segs.append(("acronym" if len(r) >= 2 else "cap", r)); i += 1
    return segs

def missing_words(sig, english_words):
    base, labels = sig, []
    if "(" in sig:
        base = sig[: sig.index("(")]
        labels = [l for l in sig[sig.index("(") + 1 : -1].split(":") if l]
    names = ([] if base in ("init", "subscript", "") else [base]) + [l for l in labels if l != "_"]
    out = []
    for name in names:
        for part in name.split("_"):
            for kind, text in segments(part):
                if kind == "digits":
                    continue
                key = text.lower() if kind in ("lower", "cap") else text
                if english_words.count(key) == 0 and key not in out:
                    out.append(key)
    return out

# ---------------------------------------------------------------- resolution (tooling.md §3.3)

GRAPH_KIND = {
    "swift.struct": "type", "swift.class": "type", "swift.enum": "type", "swift.protocol": "type",
    "swift.typealias": "type", "swift.associatedtype": "type", "swift.actor": "type",
    "swift.func": "func", "swift.method": "func", "swift.type.method": "func",
    "swift.property": "var", "swift.type.property": "var", "swift.var": "var",
    "swift.init": "init", "swift.subscript": "subscript", "swift.type.subscript": "subscript",
    "swift.enum.case": "case", "swift.macro": "macro",
}
INDEX_KIND = {4: "macro", 5: "type", 6: "type", 7: "type", 8: "type", 11: "type", 12: "func",
              16: "func", 17: "func", 18: "func", 13: "var", 19: "var", 20: "var", 21: "var",
              22: "init", 15: "case"}
IDENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*$")

def base_of(name):
    return name.split("(")[0]

def is_inside(path):
    """A project file: relative, and no path component starts with "." (.build, .swiftpm)."""
    return not path.startswith("/") and not any(c.startswith(".") for c in path.split("/"))

def project_module_usrs(occs, file_filter):
    """USRs of occurrences that mangle a project module: s:<len><module>... (ASCII module names)."""
    mods = {o["module"] for o in occs if file_filter(o["file"])}
    prefixes = tuple(f"s:{len(m.encode())}{m}" for m in mods if m.isascii())
    return {o["usr"] for o in occs if prefixes and o["usr"].startswith(prefixes)} | \
           {r[1] for o in occs for r in o["rels"] if prefixes and r[1].startswith(prefixes)}

# Members the compiler synthesizes in the project's own types for a conformance (tooling.md §3.3,
# step 1d): the index records their uses against the synthesized declaration, which has no
# declaration occurrence, so they are mapped to the requirement by name.
SYNTHESIZED = {
    "allCases": ("Swift", "Swift.CaseIterable", "allCases", "var"),
    "rawValue": ("Swift", "Swift.RawRepresentable", "rawValue", "var"),
    "init(rawValue:)": ("Swift", "Swift.RawRepresentable", "init(rawValue:)", "init"),
    "hash(into:)": ("Swift", "Swift.Hashable", "hash(into:)", "func"),
    "encode(to:)": ("Swift", "Swift.Encodable", "encode(to:)", "func"),
    "init(from:)": ("Swift", "Swift.Decodable", "init(from:)", "init"),
}

def collect_uses(occs, excluded_usrs, file_filter, declared=None):
    uses = []
    for o in occs:
        if not file_filter(o["file"]) or o["roles"] & IMPLICIT:
            continue
        if o["roles"] & REF and not o["roles"] & (DECL | DEF):
            if declared is not None and o["usr"] in excluded_usrs and o["usr"] not in declared \
                    and o["name"] in SYNTHESIZED:
                uses.append(("synthesized:" + o["name"], o["name"], o["kind"], "requirement", o["file"], o["line"]))
                continue
            if o["usr"] in excluded_usrs or o["kind"] in (1, 25) or o["subkind"] == 1013:
                continue
            if re.match(r"^[A-Za-z]+:", o["name"]):
                continue  # accessor
            uses.append((o["usr"], o["name"], o["kind"], "reference", o["file"], o["line"]))
        if o["roles"] & (DECL | DEF):
            for roles, usr in o["rels"]:
                if roles & OVERRIDE_OF and usr not in excluded_usrs:
                    uses.append((usr, o["name"], o["kind"], "implements", o["file"], o["line"]))
    return uses

def resolve(uses, table, requirements, config):
    rows = {}
    for usr, name, ikind, context, file, line in uses:
        if context == "implements":
            context = "requirement" if (usr in requirements or usr not in table) else "override"
        t = table.get(usr)
        unresolved, no_group = False, False
        if usr.startswith("synthesized:"):
            group, ns, sig, kind = SYNTHESIZED[usr[len("synthesized:"):]]
            label = group
            key = (ns, sig, kind)
            r = rows.setdefault(key, dict(ns=ns, sig=sig, kind=kind, group=label, uses=0, contexts=set(),
                                          unresolved=False, no_group=False, first=None))
            r["uses"] += 1; r["contexts"].add("requirement")
            if r["first"] is None or (file, line) < r["first"]: r["first"] = (file, line)
            continue
        if t:
            module, ext, path, gkind = t
            kind = GRAPH_KIND.get(gkind)
            if kind is None or not IDENT.match(base_of(path[-1]) or "init"):
                continue
            home = ext or module
            group = group_of(config, home)
            no_group = group is None
            prefix = group or home
            ns = "#macro" if kind == "macro" else prefix + ("." + ".".join(path[:-1]) if len(path) > 1 else "")
            sig, label = path[-1], prefix
        else:
            m = re.match(r"^s:So(\d+)", usr)
            container = None
            if m:
                n = int(m.group(1)); start = m.end()
                cname = usr[start : start + n]
                for cu, (cmod, cext, cpath, ck) in table.items():
                    if cu.startswith("c:") and cpath == [cname]:
                        container = (cmod, cname); break
            kind = INDEX_KIND.get(ikind, "other")
            if kind == "other" or not IDENT.match(base_of(name) or "init"):
                continue
            if container:
                group = group_of(config, container[0])
                no_group = group is None
                prefix = group or container[0]
                ns, sig, label = prefix + "." + container[1], name, prefix
            else:
                unresolved = True
                ns, sig, label = "?", name, "?"
        key = (ns, sig, kind)
        r = rows.setdefault(key, dict(ns=ns, sig=sig, kind=kind, group=label, uses=0, contexts=set(),
                                      unresolved=unresolved, no_group=no_group, first=None))
        r["uses"] += 1
        if context != "reference":
            r["contexts"].add(context)
        pos = (file, line)
        if r["first"] is None or pos < r["first"]:
            r["first"] = pos
    return rows

def classify_scan(rows, manifest, macros, english_words):
    entries, unwrapped, tasks, _ = manifest
    for r in rows.values():
        fallback, words = [], None
        if r["unresolved"]:
            status, reason = "untranslated", "unresolved"
        elif r["kind"] == "macro":
            hit = any(base_of(m["english"]) == base_of(r["sig"]) for m in macros)
            status, reason = ("covered", "dictionary 5") if hit else ("untranslated", "not-in-dictionary-5")
        elif r["no_group"]:
            status, reason = "untranslated", "no-group"
        elif (r["ns"], r["sig"]) in entries:
            e = entries[(r["ns"], r["sig"])]
            status, reason = "covered", "wrapped"
            fallback = e.get("fallback", [])
        elif (r["ns"], r["sig"]) in unwrapped:
            u = unwrapped[(r["ns"], r["sig"])]
            if u["reason"] == "no-rename-needed":
                status, reason = "covered", "no-rename-needed"
            else:
                status, reason = "untranslated", u["reason"]
                fallback = [u["fallback"]] if "fallback" in u else []
                words = u.get("words")
        else:
            status, reason = "untranslated", "not-selected"
        if reason in ("not-selected", "no-group", "unresolved"):
            words = missing_words(r["sig"], english_words)
        parts = [reason]
        if fallback:
            parts.append("fallback: " + ", ".join(fallback))
        if r["contexts"]:
            parts.append("implements: " + ", ".join(sorted(r["contexts"])))
        if words:
            parts.append("words: " + ", ".join(words))
        r["status"], r["note"] = status, "; ".join(parts)
        r["selectable"] = not (r["unresolved"] or r["no_group"] or r["kind"] == "macro"
                               or r["ns"].startswith("?") or r["ns"].startswith("#"))

# ---------------------------------------------------------------- formats (tooling.md §3.5)

def ordered(rows):
    return sorted(rows.values(), key=lambda r: (r["group"], r["ns"], r["sig"], r["kind"]))

def counts(rs):
    c = sum(1 for r in rs if r["status"] == "covered")
    return c, len(rs) - c

def table_text(label, resolution, rows):
    rs = ordered(rows)
    c, u = counts(rs)
    out = [f"gikh scan: {label}: {len(rs)} symbols, {c} covered, {u} untranslated (resolution: {resolution})"]
    cells = [[r["status"], r["ns"], r["sig"], r["kind"], str(r["uses"]), r["note"]] for r in rs]
    widths = [max([len(x[i]) for x in cells] + [0]) for i in range(5)]
    def line(x):
        return "  ".join([x[i].ljust(widths[i]) for i in range(5)] + [x[5]]).rstrip(" ")
    groups = []
    for r, x in zip(rs, cells):
        if not groups or groups[-1][0] != r["group"]:
            groups.append((r["group"], []))
        groups[-1][1].append((r, x))
    for g, members in groups:
        gc, gu = counts([r for r, _ in members])
        out.append("")
        out.append(f"{g}: {gc} covered, {gu} untranslated")
        out.extend(line(x) for _, x in members)
    return "\n".join(out) + "\n"

def yaml_text(label, resolution, rows):
    rs = ordered(rows)
    out = [f"# GENERATED by `gikh scan`: {label} (resolution: {resolution}). Loads as bibliotek/selection.yaml.",
           "format: 1"]
    selectable_any = any(r["selectable"] for r in rs)
    out.append("symbols:" if selectable_any else "symbols: []")
    seen, group = set(), None
    for r in rs:
        if r["group"] != group:
            group = r["group"]
            gc, gu = counts([x for x in rs if x["group"] == group])
            out.append(f"  # {group}: {gc} covered, {gu} untranslated")
        detail = f'{r["kind"]}, uses: {r["uses"]}; {r["note"]}'
        if r["selectable"] and (r["ns"], r["sig"]) not in seen:
            seen.add((r["ns"], r["sig"]))
            out.append(f'  - {{namespace: {r["ns"]}, english: "{r["sig"]}"}}  # {r["status"]}: {detail}')
        else:
            out.append(f'  # {r["status"]}: {r["ns"]} {r["sig"]}: {detail}')
    return "\n".join(out) + "\n"

def diff_text(label, rows, selection, selection_label):
    used = {(r["ns"], r["sig"]) for r in rows.values() if r["selectable"]}
    sel = set(selection)
    out = [f"--- {selection_label}", f"+++ gikh scan: {label}"]
    for ns, sig in sorted(used | sel):
        if (ns, sig) in used and (ns, sig) not in sel:
            out.append(f'+  - {{namespace: {ns}, english: "{sig}"}}')
        elif (ns, sig) in sel and (ns, sig) not in used:
            out.append(f'-  - {{namespace: {ns}, english: "{sig}"}}')
    return "\n".join(out) + "\n"

# ---------------------------------------------------------------- audit (tooling.md §4)

def audit_text(label, rows, manifest, macros, modec_map):
    entries, unwrapped, tasks, _ = manifest
    rs = sorted(rows.values(), key=lambda r: (r["ns"], r["sig"], r["kind"]))
    out_rows = []
    for r in rs:
        status, parts = None, []
        if r["unresolved"]:
            status, parts = "uncovered", ["unresolved"]
        elif r["kind"] == "macro":
            m = [m for m in macros if base_of(m["english"]) == base_of(r["sig"])]
            status, parts = (("fallback", ["dictionary 5", f'fallback: macro (task {m[0]["task"]})'])
                             if m else ("uncovered", ["not-in-dictionary-5"]))
        elif r["no_group"]:
            status, parts = "uncovered", ["no-group"]
        elif r["contexts"]:
            cls = sorted(r["contexts"])[0]
            if cls in tasks:
                status, parts = "fallback", [("wrapped" if (r["ns"], r["sig"]) in entries else "not-selected"),
                                             f"fallback: {cls} (task {tasks[cls]})"]
            else:
                status, parts = "uncovered", [f"fallback: {cls} (no task)"]
        elif (r["ns"], r["sig"]) in entries:
            status, parts = "wrapped", ["wrapped"]
        elif (r["ns"], r["sig"]) in unwrapped:
            u = unwrapped[(r["ns"], r["sig"])]
            if u["reason"] == "no-rename-needed":
                continue
            cls = u.get("fallback")
            if cls and cls in tasks:
                status, parts = "fallback", [u["reason"], f"fallback: {cls} (task {tasks[cls]})"]
            else:
                status, parts = "uncovered", [u["reason"]]
        else:
            status, parts = "uncovered", ["not-selected"]
        if r["kind"] == "init" and all(l == "_" for l in r["sig"][r["sig"].index("(") + 1 : -1].split(":") if l):
            continue  # nothing English is written for init() / init(_:)
        mf, ml = r["first"]
        first = f"{modec_map[mf]}:{ml - 1}"
        out_rows.append((status, [status, r["ns"], r["sig"], r["kind"], str(r["uses"]), first, "; ".join(parts)]))
    f = sum(1 for s, _ in out_rows if s == "fallback")
    w = sum(1 for s, _ in out_rows if s == "wrapped")
    u = sum(1 for s, _ in out_rows if s == "uncovered")
    out = [f"gikh audit: {label}: {len(out_rows)} symbols used in English in Mode C: {f} fallback, {w} wrapped, {u} uncovered"]
    if out_rows:
        out.append("")
        cells = [x for _, x in out_rows]
        widths = [max(len(x[i]) for x in cells) for i in range(6)]
        for x in cells:
            out.append("  ".join([x[i].ljust(widths[i]) for i in range(6)] + [x[6]]).rstrip(" "))
    return "\n".join(out) + "\n"

# ---------------------------------------------------------------- main

def main():
    cmd, fx, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(outdir, exist_ok=True)
    config = load_config(os.path.join(fx, "config.yaml"))
    manifest = load_manifest(os.path.join(fx, "manifest.yaml"))
    macros = load_macros(os.path.join(fx, "macros-and-selectors.yaml"))
    if cmd in ("scan", "syntactic"):
        english_words = load_lexicon_english(os.path.join(fx, "lexicon"))
        if cmd == "scan":
            table, requirements = load_graphs(os.path.join(fx, "symbolgraphs"))
            occs = load_dump(os.path.join(fx, "index-dump.tsv"))
            project_usrs = {o["usr"] for o in occs if is_inside(o["file"]) and o["roles"] & (DECL | DEF)}
            declared = set(project_usrs)
            project_usrs |= project_module_usrs(occs, is_inside)
            uses = collect_uses(occs, project_usrs, is_inside, declared)
            rows = resolve(uses, table, requirements, config)
            classify_scan(rows, manifest, macros, english_words)
            label = "NoteTool"
            open(os.path.join(outdir, "expected.table.txt"), "w").write(table_text(label, "index", rows))
            open(os.path.join(outdir, "expected.yaml"), "w").write(yaml_text(label, "index", rows))
            sel = load_selection(os.path.join(fx, "selection.yaml"))
            open(os.path.join(outdir, "expected.diff"), "w").write(diff_text(label, rows, sel, "selection.yaml"))
        else:
            rows = {}
            for ns, sig, kind, uses in SYNTACTIC_ROWS:
                rows[(ns, sig, kind)] = dict(ns=ns, sig=sig, kind=kind, group="?", uses=uses, contexts=set(),
                                             unresolved=False, no_group=False, first=None)
            classify_syntactic(rows, manifest, english_words)
            open(os.path.join(outdir, "expected-syntactic.table.txt"), "w").write(table_text("NoteTool", "syntactic", rows))
            open(os.path.join(outdir, "expected-syntactic.yaml"), "w").write(yaml_text("NoteTool", "syntactic", rows))
    elif cmd == "audit":
        table, requirements = load_graphs(os.path.join(fx, "symbolgraphs"))
        occs = load_dump(os.path.join(fx, "index-dump.tsv"))
        modec_map = dict(l.split("\t") for l in open(os.path.join(fx, "modec-files.tsv"), encoding="utf-8").read().split("\n") if l)
        wrappers = {m["compiled"] for m in manifest[3]}
        project = {o["usr"] for o in occs if o["file"] in modec_map and o["roles"] & (DECL | DEF)}
        wrapped_usrs = {o["usr"] for o in occs if o["module"] in wrappers and o["roles"] & (DECL | DEF)}
        uses = collect_uses(occs, project | wrapped_usrs, lambda f: f in modec_map)
        rows = resolve(uses, table, requirements, config)
        open(os.path.join(outdir, "expected.txt"), "w").write(audit_text("fixture", rows, manifest, macros, modec_map))

# Syntactic rows for the NoteTool fixture, derived by hand from tooling.md §3.4.
SYNTACTIC_ROWS = [
    ("?", "Codable", "type", 1), ("?", "CustomStringConvertible", "type", 1), ("?", "Date", "type", 2),
    ("?", "FileManager", "type", 1), ("?", "JSONEncoder", "type", 1), ("?", "String", "type", 3),
    ("?", "URL", "type", 1), ("?", "count", "var", 1), ("?", "encode(_:)", "func", 1),
    ("?", "fileExists(atPath:)", "func", 1), ("?", "map(_:)", "func", 1), ("?", "path", "var", 1),
    ("?", "print(_:_:terminator:)", "func", 1), ("?", "split(separator:)", "func", 1),
    ("?", "uppercased()", "func", 1), ("?", "write(to:)", "func", 1),
    ("?.Date", "init()", "init", 1), ("?.FileManager", "default", "var", 1),
    ("?.JSONEncoder", "init()", "init", 1), ("?.String", "init(_:)", "init", 1),
    ("?.URL", "init(fileURLWithPath:)", "init", 1),
]

def classify_syntactic(rows, manifest, english_words):
    entries, unwrapped, _, _ = manifest
    known = list(entries) + [k for k, u in unwrapped.items() if u["reason"] == "no-rename-needed"]
    for r in rows.values():
        if r["ns"] == "?":
            hit = any(sig == r["sig"] for _, sig in known)
        else:
            t = r["ns"][2:]
            hit = any(sig == r["sig"] and ns.split(".")[-1] == t for ns, sig in known)
        r["status"] = "covered" if hit else "untranslated"
        parts = ["syntactic"]
        if not hit:
            w = missing_words(r["sig"], english_words)
            if w:
                parts.append("words: " + ", ".join(w))
        r["note"] = "; ".join(parts)
        r["selectable"] = False

if __name__ == "__main__":
    main()
