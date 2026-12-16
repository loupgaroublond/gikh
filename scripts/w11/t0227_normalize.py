#!/usr/bin/env python3
"""Normalises the output of `swiftc -typecheck -Xfrontend -dump-macro-expansions` as experiment S1 did
(evidence/W11/spikes/macros-expansion-diff.txt), so the English and the Yiddish use of a macro can be compared:

  * mangled names and macro-expansion file names (they contain the macro's name, which differs by spelling),
  * the base64 strings that encode mangled names,
  * the fixture's own file name and the line:column of a position (the Yiddish spelling has other columns),
  * the Yiddish name of each of the five macros, written as the English one.

Usage: t0227_normalize.py <file>   (prints the normalised text)
"""
import re
import sys

NAMES = {
    "״צושטאַנד": "State",
    "״באַאָבאַכטבאַר": "Observable",
    "״מאָדעל": "Model",
    "״אָנפֿרעג": "Query",
    "״פּרעדיקאַט": "Predicate",
    "סאָרטירן": "sort",
}


def normalize(text: str) -> str:
    for yiddish, english in NAMES.items():
        text = text.replace(yiddish, english)
    text = re.sub(r"@__swiftmacro_[A-Za-z0-9_$]+", "@__swiftmacro_X", text)
    text = re.sub(r"\$s[A-Za-z0-9_$]{6,}", "$sMANGLED", text)
    text = re.sub(r'"[A-Za-z0-9+/=]{16,}"', '"B64"', text)
    text = re.sub(r"[A-Za-z0-9_-]+\.(?:en|yi)\.swift", "FIXTURE.swift", text)
    text = re.sub(r"FIXTURE\.swift:\d+:\d+", "FIXTURE.swift:L:C", text)
    text = re.sub(r"(@[A-Za-z_]+(?:\.\w+)*):\d+:\d+", r"\1:L:C", text)
    return text


if __name__ == "__main__":
    sys.stdout.write(normalize(open(sys.argv[1], encoding="utf-8").read()))
