"""Spelling rules of the 2026-12 spelling pass (D-0141 ligatures, D-0142 pointing).

Pure functions over Unicode scalars; no file access. Used by respell.py.
"""
import re

VAV, YUD = "ו", "י"
TSVEY_VOVN, VOV_YUD, TSVEY_YUDN = "װ", "ױ", "ײ"
PASEKH, KHIRIK, DAGESH, RAFE = "ַ", "ִ", "ּ", "ֿ"
PE, FINAL_PE, ALEF = "פ", "ף", "א"
GERSHAYIM, MAQAF = "״", "־"

def is_letter(c):
    return "א" <= c <= "ת" or "װ" <= c <= "ײ"

def is_mark(c):
    return "֑" <= c <= "ׇ" and c not in "־׀׃׆"

# A Yiddish word as docs/lexicon-format.md 2.4 defines it: letters, marks, and a gershayim
# between a letter or mark and a letter.
WORD = re.compile(
    r"[א-תװ-ײ](?:[א-תװ-ײ֑-ׇֽֿׁׂׅׄ]"
    r"|״(?=[א-תװ-ײ]))*")

def units(word):
    """The word as a list of (base, marks) pairs; a gershayim is its own unit."""
    out = []
    for c in word:
        if is_mark(c) and out:
            out[-1] = (out[-1][0], out[-1][1] + c)
        else:
            out.append((c, ""))
    return out

def ligaturize(word):
    """Two-letter digraphs written as the ligatures, greedily from the left.

    וו -> װ, וי -> ױ, יי -> ײ, ייַ -> ײַ. A letter that carries a point is never the first half
    of a pair; a second half may carry only a pasekh (ייַ). So ייִ, ויִ and ווּ keep their pointed
    letter as a letter of its own (ייִדיש, רויִק, װוּ).
    """
    u = units(word)
    out, i = [], 0
    while i < len(u):
        b, m = u[i]
        if i + 1 < len(u) and m == "":
            b2, m2 = u[i + 1]
            if b == VAV and b2 == VAV and m2 == "":
                out.append(TSVEY_VOVN); i += 2; continue
            if b == VAV and b2 == YUD and m2 == "":
                out.append(VOV_YUD); i += 2; continue
            if b == YUD and b2 == YUD and m2 in ("", PASEKH):
                out.append(TSVEY_YUDN + m2); i += 2; continue
        out.append(b + m); i += 1
    return "".join(out)

def long_runs(word):
    """Runs of three or more ו/י letters in a row: the split is decided per word (D-0141)."""
    runs, cur = [], []
    for b, m in units(word):
        if b in (VAV, YUD):
            cur.append(b + m)
        else:
            if len(cur) >= 3: runs.append("".join(cur))
            cur = []
    if len(cur) >= 3: runs.append("".join(cur))
    return runs

def has_two_letter_digraph(word):
    return ligaturize(word) != word

def bare_pe(word):
    """True if the word holds a פ with no point (a final ף is never pointed and is fine)."""
    return any(b == PE and m == "" for b, m in units(word))

NOT_YIVO = {("ב", DAGESH), ("ד", DAGESH), ("ג", DAGESH), ("ת", RAFE), ("כ", RAFE)}

def non_yivo_pointed(word):
    """True if the word uses בּ דּ גּ תֿ כֿ: on the keyboard but not letters of the YIVO standard."""
    return any((b, m) in NOT_YIVO for b, m in units(word))

def bare_alef_inside(word):
    """True if an unpointed א is followed by anything but ו י ױ ײ (a hint, not a rule:
    Hebrew-origin words write a bare alef)."""
    u = units(word)
    for i, (b, m) in enumerate(u):
        if b == ALEF and m == "":
            nxt = u[i + 1][0] if i + 1 < len(u) else ""
            if nxt not in (VAV, YUD, VOV_YUD, TSVEY_YUDN, TSVEY_VOVN):
                return True
    return False
