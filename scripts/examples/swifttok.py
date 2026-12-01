# A small Swift tokenizer for the W09 checks (docs/w09-test-plan.md §2.2 W09x.5, .10, .11).
# name: an independent Swift tokenizer (Mode B and Swift) for the W09 checks
#
# Written for the checks, independent of GikhCore's lexer. It reads Mode B (`.gikh`, slashes
# flipped, bidi markers in code) or ordinary Swift (Mode A and Mode C) and returns every token with
# its kind, its text, its 1-based line and its 1-based column counted in Unicode scalars (the unit
# docs/mode-b-lexer.md §2 uses). It accounts for every scalar: concatenating the token texts gives
# the input back, which tokenize() asserts.
#
# Kinds: word (identifier-shaped, keywords included, backticked words, $-words), pound (`#` + word),
# attr (`@` + word, the word only is the token text after the @ punct), number, op, punct,
# keyslash (`\` in Swift / `/` in Mode B, the key-path backslash), str_open, str_text, interp_open,
# interp_close, str_close, regex, ws, nl, marker, line_comment, block_comment, other.
# Tokens inside an interpolation carry depth >= 1.
#
# Usage as a module: tokenize(text, mode) with mode "B" or "swift". Not a validator: input that
# Swift would reject is tokenized as far as possible and the rest is "other".

import unicodedata

MARKERS = {"\u200f", "\u2067", "\u2066", "\u2068", "\u2069"}  # RLM, RLI, LRI, FSI, PDI

_HEAD_RANGES = [
    (0x00A8, 0x00A8), (0x00AA, 0x00AA), (0x00AD, 0x00AD), (0x00AF, 0x00AF), (0x00B2, 0x00B5),
    (0x00B7, 0x00BA), (0x00BC, 0x00BE), (0x00C0, 0x00D6), (0x00D8, 0x00F6), (0x00F8, 0x00FF),
    (0x0100, 0x02FF), (0x0370, 0x167F), (0x1681, 0x180D), (0x180F, 0x1DBF), (0x1E00, 0x1FFF),
    (0x200B, 0x200D), (0x202A, 0x202E), (0x203F, 0x2040), (0x2054, 0x2054), (0x2060, 0x206F),
    (0x2070, 0x20CF), (0x2100, 0x218F), (0x2460, 0x24FF), (0x2776, 0x2793), (0x2C00, 0x2DFF),
    (0x2E80, 0x2FFF), (0x3004, 0x3007), (0x3021, 0x302F), (0x3031, 0x303F), (0x3040, 0xD7FF),
    (0xF900, 0xFD3D), (0xFD40, 0xFDCF), (0xFDF0, 0xFE1F), (0xFE30, 0xFE44), (0xFE47, 0xFFFD),
    (0x10000, 0xEFFFD),
]
_CONT_RANGES = [(0x0300, 0x036F), (0x1DC0, 0x1DFF), (0x20D0, 0x20FF), (0xFE20, 0xFE2F)]
_OP_RANGES = [
    (0x00A1, 0x00A7), (0x00A9, 0x00A9), (0x00AB, 0x00AC), (0x00AE, 0x00AE), (0x00B0, 0x00B1),
    (0x00B6, 0x00B6), (0x00BB, 0x00BB), (0x00BF, 0x00BF), (0x00D7, 0x00D7), (0x00F7, 0x00F7),
    (0x2016, 0x2017), (0x2020, 0x2027), (0x2030, 0x203E), (0x2041, 0x2053), (0x2055, 0x205E),
    (0x2190, 0x23FF), (0x2500, 0x2775), (0x2794, 0x2BFF), (0x2E00, 0x2E7F), (0x3001, 0x3003),
    (0x3008, 0x3020), (0x3030, 0x3030),
]


def _in(ranges, c):
    o = ord(c)
    for lo, hi in ranges:
        if lo <= o <= hi:
            return True
    return False


def is_marker(c):
    return c in MARKERS


def word_start(c):
    if c == "_" or ("a" <= c <= "z") or ("A" <= c <= "Z"):
        return True
    if ord(c) < 0x80 or c in MARKERS:
        return False
    return _in(_HEAD_RANGES, c) and unicodedata.category(c) != "Cf"


def word_char(c):
    if word_start(c) or ("0" <= c <= "9"):
        return True
    return ord(c) >= 0x80 and _in(_CONT_RANGES, c)


def op_char(c, mode):
    if c in "=-+!*%<>&|^~?":
        return True
    if c == ("\\" if mode == "B" else "/"):
        return True
    return ord(c) >= 0x80 and _in(_OP_RANGES, c)


def is_latin_letter(c):
    """A letter of the Unicode script Latin (ASCII, accented, fullwidth...)."""
    if not unicodedata.category(c).startswith("L"):
        return False
    try:
        return "LATIN" in unicodedata.name(c)
    except ValueError:
        return False


class Token:
    __slots__ = ("kind", "text", "line", "col", "depth")

    def __init__(self, kind, text, line, col, depth):
        self.kind, self.text, self.line, self.col, self.depth = kind, text, line, col, depth

    def __repr__(self):
        return "%s(%r @%d:%d)" % (self.kind, self.text, self.line, self.col)


def tokenize(text, mode="swift"):
    """mode: "B" for Mode B (.gikh), anything else for ordinary Swift."""
    if mode == "B":
        key, esc_interp = "/", "/"
    else:
        key, esc_interp = "\\", "\\"
    toks = []
    n = len(text)
    i = 0
    line, col = 1, 1
    # stack of contexts: ("code", paren_depth) or ("str", hashes, multiline)
    stack = [["code", 0]]

    def emit(kind, j):
        nonlocal i, line, col
        t = text[i:j]
        depth = sum(1 for s in stack if s[0] == "code") - 1
        toks.append(Token(kind, t, line, col, depth))
        # advance line/col over t (\r\n is one line end)
        k = 0
        while k < len(t):
            ch = t[k]
            if ch == "\r":
                if k + 1 < len(t) and t[k + 1] == "\n":
                    k += 1
                line += 1
                col = 1
            elif ch == "\n":
                line += 1
                col = 1
            else:
                col += 1
            k += 1
        i = j

    while i < n:
        top = stack[-1]
        if top[0] == "str":
            hashes, multi = top[1], top[2]
            close = ('"""' if multi else '"') + "#" * hashes
            j = i
            while j < n:
                if text.startswith(close, j) and not (j + len(close) < n and text[j + len(close)] == "#"):
                    break
                if not multi and text[j] in "\r\n":
                    break
                if text.startswith(esc_interp + "#" * hashes + "(", j):
                    break
                if text[j] == "\\" and text.startswith("\\" + "#" * hashes, j) and j + 1 + hashes < n:
                    if mode == "B" or text[j + 1 + hashes] != "(":
                        j += 2 + hashes
                        continue
                j += 1
            if j > i:
                emit("str_text", j)
                continue
            if i >= n:
                break
            if text.startswith(close, i):
                emit("str_close", i + len(close))
                stack.pop()
                continue
            if text.startswith(esc_interp + "#" * hashes + "(", i):
                emit("interp_open", i + 2 + hashes)
                stack.append(["code", 0])
                continue
            # unterminated single-line string: leave string state
            stack.pop()
            continue

        c = text[i]
        if c in MARKERS:
            emit("marker", i + 1)
            continue
        if c in " \t\x0b\x0c":
            j = i
            while j < n and text[j] in " \t\x0b\x0c":
                j += 1
            emit("ws", j)
            continue
        if c == "\r" and text.startswith("\r\n", i):
            emit("nl", i + 2)
            continue
        if c in "\r\n":
            emit("nl", i + 1)
            continue
        if text.startswith("//", i):
            j = i
            while j < n and text[j] not in "\r\n":
                j += 1
            emit("line_comment", j)
            continue
        if text.startswith("/*", i):
            depth, j = 1, i + 2
            while j < n and depth:
                if text.startswith("/*", j):
                    depth += 1
                    j += 2
                elif text.startswith("*/", j):
                    depth -= 1
                    j += 2
                else:
                    j += 1
            emit("block_comment", j)
            continue
        # strings: #^n " (n >= 0)
        j = i
        while j < n and text[j] == "#":
            j += 1
        if j < n and text[j] == '"':
            hashes = j - i
            multi = text.startswith('"""', j)
            emit("str_open", j + (3 if multi else 1))
            stack.append(["str", hashes, multi])
            continue
        if j > i and j < n and text[j] == "/":
            hashes = j - i
            k = j + 1
            closing = "/" + "#" * hashes
            while k < n:
                if text[k] == "\\":
                    k += 2
                    continue
                if text.startswith(closing, k):
                    k += len(closing)
                    break
                k += 1
            emit("regex", k)
            continue
        if c == "#" and i + 1 < n and word_start(text[i + 1]):
            k = i + 1
            while k < n and word_char(text[k]):
                k += 1
            emit("pound", k)
            continue
        if c == key and mode == "B" and c == "/":
            emit("keyslash", i + 1)
            continue
        if c == "\\" and mode != "B":
            emit("keyslash", i + 1)
            continue
        if c == "`":
            k = text.find("`", i + 1)
            if k == -1 or "\n" in text[i:k]:
                emit("other", i + 1)
            else:
                emit("word", k + 1)
            continue
        if word_start(c) or (c == "$" and i + 1 < n and word_char(text[i + 1])):
            k = i + 1
            while k < n and (word_char(text[k]) or text[k] == "$"):
                k += 1
            emit("word", k)
            continue
        if "0" <= c <= "9":
            k = i + 1
            while k < n and (text[k].isascii() and (text[k].isalnum() or text[k] == "_")):
                k += 1
            prev = next((t for t in reversed(toks) if t.kind not in ("ws", "marker")), None)
            if not (prev and prev.kind == "punct" and prev.text == "."):
                if k + 1 < n and text[k] == "." and "0" <= text[k + 1] <= "9":
                    k += 1
                    while k < n and (text[k].isascii() and (text[k].isalnum() or text[k] == "_")):
                        k += 1
            body = text[i:k]
            hexa = body[:2] in ("0x", "0X")
            if k + 1 < n and text[k] in "+-" and "0" <= text[k + 1] <= "9" and (
                    (not hexa and body[-1] in "eE") or (hexa and body[-1] in "pP")):
                k += 1
                while k < n and (text[k].isascii() and (text[k].isalnum() or text[k] == "_")):
                    k += 1
            emit("number", k)
            continue
        if c == "." and i + 1 < n and (text[i + 1] == "." or op_char(text[i + 1], mode)):
            k = i + 1
            while k < n and (text[k] == "." or op_char(text[k], mode)):
                k += 1
            emit("op", k)
            continue
        if op_char(c, mode):
            k = i + 1
            while k < n and (op_char(text[k], mode) or (ord(text[k]) >= 0x80 and _in(_CONT_RANGES, text[k]))):
                k += 1
            emit("op", k)
            continue
        if c in "()[]{},:;@#.$":
            if c == "(" and len(stack) > 1:
                top[1] += 1
            if c == ")" and len(stack) > 1:
                if top[1] == 0:
                    emit("interp_close", i + 1)
                    stack.pop()
                    continue
                top[1] -= 1
            emit("punct", i + 1)
            continue
        emit("other", i + 1)

    assert "".join(t.text for t in toks) == text, "tokenizer lost text"
    return toks


def code_tokens(toks):
    """Tokens that are code, not trivia (whitespace, line ends, markers, comments)."""
    return [t for t in toks if t.kind not in ("ws", "nl", "marker", "line_comment", "block_comment")]


if __name__ == "__main__":
    import sys
    mode = sys.argv[1]
    for path in sys.argv[2:]:
        for t in tokenize(open(path, encoding="utf-8", newline="").read(), mode):
            print("%s:%d:%d\t%s\t%r" % (path, t.line, t.col, t.kind, t.text))
