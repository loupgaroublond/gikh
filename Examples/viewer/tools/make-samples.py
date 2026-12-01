#!/usr/bin/env python3
"""Write the sample Gikh project under Samples/בײַשפּיל/ (four .gikh files in two folders).

Run with: python3 -I Examples/viewer/tools/make-samples.py   (from anywhere; `gikh` on PATH or GIKH=<path>)

The files are written to Examples/viewer/Samples/ (in no target's sources). The last step is `gikh fmt` on them
(E4, Q16): what is committed is in fmt form, and W09e.6 checks that `gikh fmt` changes nothing.

How the files are made:
- Keywords are written «english» below and replaced by their Yiddish word from the generated
  keyword table (Sources/GikhCore/Generated/CompiledKeywordTable.swift), so every keyword is spelled
  exactly as the Mode B lexer expects.
- Names are Yiddish, with ״ for a capital and ־ between words (the design doc's "Orthography").
  Words from the lexicon are used where it has one; the rest are placeholders for the sample only.
- ⟦…⟧ marks an untranslated left-to-right run (here only the module name SwiftUI, which has no
  Yiddish module yet).
- Each line is marked as the design doc's "Bidi marking" rule says: RLM, indentation, then RLI …
  PDI around the rest; LRI … PDI around a left-to-right run; FSI … PDI around a string literal.
  Two gaps the design doc leaves open are filled here as a first draft (a comment-only line is RLM +
  indentation + the comment; a trailing comment follows the line's closing PDI). The result is then
  normalized by `gikh fmt`, which is the authority for the committed form.
- Invisible characters are written as explicit code points (never as \\u escapes in this file).
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys

RLM = chr(0x200F)
LRI = chr(0x2066)
RLI = chr(0x2067)
FSI = chr(0x2068)
PDI = chr(0x2069)

here = pathlib.Path(__file__).resolve().parent
repo = here.parent.parent.parent
table_text = (repo / "Sources/GikhCore/Generated/CompiledKeywordTable.swift").read_text(encoding="utf-8")
KEYWORDS = {
    english: re.sub(r"\\u\{([0-9A-F]+)\}", lambda m: chr(int(m.group(1), 16)), escaped)
    for english, escaped in re.findall(r'KeywordRow\(english: "([^"]+)", yiddish: "([^"]+)"', table_text)
}

FILES = {
    "בײַשפּיל/״ליסטע־אַפּ.gikh": r"""
«import» ⟦SwiftUI⟧

// דער הויפּט־אַפּ: אײן פֿענצטער מיט דער ליסטע
@הויפּט
«struct» ״ליסטע־אַפּ: ״אַפּ {
    «var» גוף: «some» ״סצענע {
        ״פֿענצטער־גרופּע {
            ״הויפּט־בליק()
        }
    }
}
""",
    "בײַשפּיל/מאָדעל/״זאַך.gikh": r"""
«import» ״יסוד

/// אײן זאַך אין דער ליסטע: אַ נאָמען און אַ צאָל
«struct» ״זאַך {
    «let» נאָמען: ״שטריקל
    «var» צאָל = 1
    «var» פֿאַרטיק = «false»

    «var» באַשרײַבונג: ״שטריקל {
        «if» צאָל == 1 {
            «return» נאָמען
        }
        «return» "/(נאָמען) × /(צאָל)"
    }

    «mutating» «func» צולײגן() {
        צאָל += 1 // נאָך אײנס
    }
}
""",
    "בײַשפּיל/מאָדעל/״ליסטע.gikh": r"""
«import» ״יסוד

/* אַ ליסטע פֿון זאַכן, מיט אַ סכום */
«struct» ״ליסטע {
    «private»(«set») «var» זאַכן: [״זאַך] = []

    «var» סכום: ״גאַנצע־צאָל {
        זאַכן.צונויפֿלײגן(0) { $0 + $1.צאָל }
    }

    «var» דורכשניט: ״טאָפּל {
        זאַכן.איז־לײדיק ? 0 : ״טאָפּל(סכום) \ ״טאָפּל(זאַכן.צאָל)
    }

    «var» נעמען: [״שטריקל] {
        זאַכן.מאַפּירן(/.נאָמען)
    }

    «mutating» «func» צולײגן(_ נאָמען: ״שטריקל) {
        «guard» !נאָמען.איז־לײדיק «else» { «return» }
        «if» «let» אינדעקס = זאַכן.ערשטער־אינדעקס(וווּ: { $0.נאָמען == נאָמען }) {
            זאַכן[אינדעקס].צולײגן()
        } «else» {
            זאַכן.צולײגן(״זאַך(נאָמען: נאָמען))
        }
    }

    «func» סאָרטירט() -> [״זאַך] {
        זאַכן.סאָרטירט { $0.נאָמען < $1.נאָמען }
    }
}
""",
    "בײַשפּיל/בליק/״הויפּט־בליק.gikh": r"""
«import» ⟦SwiftUI⟧

«struct» ״הויפּט־בליק: ״בליק {
    @״צושטאַנד «private» «var» ליסטע = ״ליסטע()
    @״צושטאַנד «private» «var» נײַער־נאָמען = ""

    «var» גוף: «some» ״בליק {
        ״ווערטיקאַלע־קופּע(אויסגלײַכונג: .אָנהײב, אָפּשטאַנד: 8) {
            ״טעקסט("מײַן ליסטע")
                .שריפֿט(.טיטל)
            «for» זאַך «in» ליסטע.סאָרטירט() {
                ״טעקסט(זאַך.באַשרײַבונג)
            }
            ״טעקסט("סך־הכּל: /(ליסטע.סכום), דורכשניט: /(ליסטע.דורכשניט)")
            ״טעקסט־פֿעלד("נײַע זאַך", טעקסט: $נײַער־נאָמען)
            ״קנעפּל("צולײגן") {
                ליסטע.צולײגן(נײַער־נאָמען)
                נײַער־נאָמען = ""
            }
        }
        .פּאָלסטער(12.5)
    }
}
""",
}

ALLOWED_MARKS = {0x05B4, 0x05B7, 0x05B8, 0x05BC, 0x05BF, 0x05C2}
MARKERS = {0x200F, 0x2066, 0x2067, 0x2068, 0x2069}


def check_scalars(path, text):
    for offset, character in enumerate(text):
        value = ord(character)
        allowed = (
            character == "\n"
            or 0x20 <= value < 0x7F
            or 0x05D0 <= value <= 0x05EA
            or 0x05F0 <= value <= 0x05F4
            or value == 0x05BE
            or value == 0x00D7
            or value in ALLOWED_MARKS
            or value in MARKERS
        )
        if not allowed:
            raise SystemExit(f"{path}: unexpected scalar U+{value:04X} at offset {offset}")


def split_comment(code):
    """Splits a line at a comment that starts outside a string literal."""
    inside_string = False
    for offset, character in enumerate(code):
        if character == '"':
            inside_string = not inside_string
        elif not inside_string and code.startswith(("//", "/*"), offset):
            return code[:offset].rstrip(), code[offset:]
    return code, ""


def mark_code(code):
    code = re.sub(r"«([A-Za-z#]+)»", lambda m: KEYWORDS[m.group(1)], code)
    code = re.sub(r"⟦([^⟧]*)⟧", lambda m: LRI + m.group(1) + PDI, code)
    return re.sub(r'"[^"]*"', lambda m: FSI + m.group(0) + PDI, code)


def mark_line(line):
    if not line.strip():
        return ""
    body = line.lstrip(" ")
    indentation = line[: len(line) - len(body)]
    code, comment = split_comment(body)
    if not code:
        return RLM + indentation + comment
    marked = RLM + indentation + RLI + mark_code(code) + PDI
    return marked + " " + comment if comment else marked


for relative, source in FILES.items():
    path = here.parent / "Samples" / relative
    path.parent.mkdir(parents=True, exist_ok=True)
    lines = source.strip("\n").split("\n")
    text = "\n".join(mark_line(line) for line in lines) + "\n"
    if "«" in text or "⟦" in text:
        raise SystemExit(f"{relative}: an unknown keyword placeholder is left")
    check_scalars(relative, text)
    path.write_text(text, encoding="utf-8")
    print(f"wrote {relative}: {len(lines)} lines")

gikh = os.environ.get("GIKH") or shutil.which("gikh")
if not gikh:
    raise SystemExit("gikh is not on PATH (set GIKH=<path to the built gikh>); the samples are written but not formatted")
subprocess.run([gikh, "fmt", str(here.parent / "Samples")], check=True)
print("gikh fmt: done")
