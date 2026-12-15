#!/usr/bin/env python3
"""The spelling pass of tasks 0186 and 0187 (D-0141, D-0142, D-0145, D-0148).

  python3 -I tools/respell/respell.py lexicon          rewrite lexicon/*.yaml, write word-map.tsv
  python3 -I tools/respell/respell.py apply PATH...    rewrite the mapped words in files (whole words)
  python3 -I tools/respell/respell.py audit            report what the rules still find in lexicon/

`lexicon` is run once: it respells every official spelling and alternative of the suggested and
candidates tiers, makes the canonical edits the user permitted (and no others), and records the
old spelling of each respelled word as a variant. word-map.tsv is the list old -> new it applied.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spelling import *
import tiers

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MAP = os.path.join(HERE, "word-map.tsv")

# The canonical respellings the user permitted (D-0141, six words) and the one new word (D-0145).
CANONICAL_RESPELL = {
    "וואַרטן": "װאַרטן", "וואַרפֿט": "װאַרפֿט", "וואַרפֿן": "װאַרפֿן",
    "וועקסל": "װעקסל", "פּריוואַט": "פּריװאַט", "אויב": "אױב",
}
CANONICAL_REPLACE = {"היטער": "היתר"}   # guard: another word, so the old one is not a variant
# The 18 words of the compound keywords (question C3, D-0148 item 2), by their English.
C3 = ["available", "unavailable", "color", "literal", "elseif", "endif", "file", "image", "key",
      "path", "selector", "source", "location", "will", "did", "higher", "lower", "than"]
# Points the YIVO standard writes and the drafts lacked (D-0142).
POINT_FIX = {"הטטפור״ל": "הטטפּור״ל", "סופאויב": "סופֿאויב"}
SUGGESTED_NOTE_TAIL = " Suggested, for the user to review."

def respelled(word):
    w = POINT_FIX.get(word, word)
    if GERSHAYIM in w:      # an acronym: each letter stands for itself, nothing is joined
        return w
    return ligaturize(w)

def split_ligatures(word):
    return word.replace(TSVEY_VOVN, VAV + VAV).replace(VOV_YUD, VAV + YUD).replace(TSVEY_YUDN, YUD + YUD)

def replace_words(text, mapping):
    return WORD.sub(lambda m: mapping.get(m.group(0), m.group(0)), text)

def load(tier):
    path = os.path.join(ROOT, "lexicon", tier + ".yaml")
    return path, open(path, encoding="utf-8").read().split("\n")

def set_variants(lines, entry, variants):
    text = entry.indent + "  variants: [" + ", ".join(variants) + "]"
    if "variants" in entry.keys:
        lines[entry.keys["variants"]] = text if variants else None
    elif variants:
        lines[entry.end - 1] += "\n" + text

def cmd_lexicon():
    files = {t: load(t) for t in ("canonical", "suggested", "candidates")}
    mapping = dict(CANONICAL_RESPELL)
    for tier in ("suggested", "candidates"):
        lines = files[tier][1]
        for e in tiers.read(lines):
            for w in [e.yiddish] + tiers.items(lines, e, "alternatives"):
                if respelled(w) != w:
                    mapping[w] = respelled(w)
    # 1. Move the C3 entries from suggested to canonical (text moved as it is, minus the
    #    sentence that says it is a suggestion; respelled by step 2).
    slines = files["suggested"][1]
    moved, drop = [], set()
    by_english = {}
    for e in tiers.read(slines):
        if "sense" not in e.keys:
            by_english[tiers.value(slines, e, "english")] = e
    for english in C3:
        e = by_english[english]
        block = [l.replace(SUGGESTED_NOTE_TAIL, "") for l in slines[e.start:e.end]]
        moved.append("\n".join(block))
        drop.update(range(e.start, e.end + (1 if slines[e.end].strip() == "" else 0)))
    files["suggested"] = (files["suggested"][0], [l for i, l in enumerate(slines) if i not in drop])
    clines = files["canonical"][1]
    while clines and clines[-1] == "":
        clines.pop()
    clines += ["", "  # ---- The words of the compound keywords (question C3; accepted by the user on 2026-12-14, D-0148) ----", ""]
    clines += "\n\n".join(moved).split("\n") + [""]
    # 2. `condition` gets a second sense (D-0148 item 9, D-0151 item 3).
    slines = files["suggested"][1]
    for e in tiers.read(slines):
        if tiers.value(slines, e, "english") == "condition":
            slines[e.start:e.end] = [
                e.indent + "- yiddish: באַדינג", e.indent + "  english: condition", e.indent + "  sense: logical",
                e.indent + '  note: "condition in the logical sense: something that must hold. Suggested, for the user to review."',
                e.indent + "  variants: [באדינג]", "",
                e.indent + "- yiddish: צושטאַנד", e.indent + "  english: condition", e.indent + "  sense: weather",
                e.indent + '  note: "condition as a state: the weather condition of the charts app (the user\'s word, D-0148 item 9). Suggested, for the user to review."',
                e.indent + "  variants: [צושטאנד]"]
            break
    # 3. Respell every tier; record variants in canonical and suggested.
    officials, taken = {}, {}
    for tier in ("canonical", "suggested", "candidates"):
        path, lines = files[tier]
        lines = "\n".join(lines).split("\n")
        entries = tiers.read(lines)
        plan = []
        for e in entries:
            old = e.yiddish
            new = CANONICAL_REPLACE.get(old, mapping.get(old, old)) if tier == "canonical" else mapping.get(old, old)
            if tier == "candidates":
                continue
            variants = [v for v in tiers.items(lines, e, "variants") if v != new]
            wanted = []
            if old != new and old not in CANONICAL_REPLACE:
                wanted.append(old)
            if GERSHAYIM not in new:
                if tier == "suggested" or old != new:
                    wanted.append(split_ligatures(new))
                wanted += [ligaturize(v) for v in variants]
            for w in wanted:
                if w != new and w not in variants:
                    variants.append(w)
            plan.append((e, new, variants))
        if tier != "candidates":
            for e, new, variants in plan:
                officials[new] = tier
            for e, new, variants in plan:
                kept = []
                for v in variants:
                    if v in officials or taken.get(v, new) != new:
                        print("variant not recorded (it is another word):", v, "for", new, file=sys.stderr)
                        continue
                    taken[v] = new; kept.append(v)
                set_variants(lines, e, kept)
        out = []
        for line in lines:
            if line is None:
                continue
            for piece in line.split("\n"):     # a variants line added above rides on its entry's last line
                if not piece.lstrip().startswith("variants: ["):
                    piece = replace_words(piece, mapping)
                    if tier == "canonical":
                        piece = replace_words(piece, CANONICAL_REPLACE)
                out.append(piece)
        open(path, "w", encoding="utf-8").write("\n".join(out))
    mapping.update(CANONICAL_REPLACE)
    with open(MAP, "w", encoding="utf-8") as f:
        f.write("# old spelling<TAB>new spelling; written by `respell.py lexicon` (tasks 0186, 0187)\n")
        for old in sorted(mapping):
            f.write(old + "\t" + mapping[old] + "\n")
    print(len(mapping), "words respelled")

def read_map():
    mapping = {}
    for line in open(MAP, encoding="utf-8"):
        if line.strip() and not line.startswith("#"):
            old, new = line.rstrip("\n").split("\t")
            mapping[old] = new
    return mapping

def cmd_apply(paths):
    mapping = read_map()
    changed = 0
    for top in paths:
        walk = [top] if os.path.isfile(top) else [os.path.join(d, f) for d, _, fs in os.walk(top) for f in fs]
        for path in sorted(walk):
            try:
                text = open(path, encoding="utf-8").read()
            except (UnicodeDecodeError, IsADirectoryError):
                continue
            new = replace_words(text, mapping)
            if new != text:
                for a, b in zip(text.split("\n"), new.split("\n")):
                    if a != b and any(mapping[w] in WORD.findall(a) for w in WORD.findall(a) if w in mapping):
                        print("LOOK (old and new spelling on one line):", path + ":", a.strip()[:160])
                open(path, "w", encoding="utf-8").write(new)
                changed += 1
    print(changed, "file(s) changed")

def cmd_audit():
    for tier in ("canonical", "suggested", "candidates"):
        path, lines = load(tier)
        words = []
        for e in tiers.read(lines):
            words += [e.yiddish] + tiers.items(lines, e, "alternatives")
        words = list(dict.fromkeys(words))
        print(tier + ":", len(words), "spellings")
        for name, test in (("two-letter digraph", has_two_letter_digraph), ("unpointed pe", bare_pe),
                           ("letter not in the YIVO standard", non_yivo_pointed),
                           ("bare alef before a consonant (a hint)", bare_alef_inside)):
            hits = [w for w in words if test(w)]
            print("  " + name + ":", len(hits), " ".join(hits))

if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "lexicon": cmd_lexicon()
    elif cmd == "apply": cmd_apply(sys.argv[2:])
    elif cmd == "audit": cmd_audit()
    else: sys.exit(__doc__)
