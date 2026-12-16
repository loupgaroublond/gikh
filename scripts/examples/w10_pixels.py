#!/usr/bin/env python3
# name: W10.3: the highlighter's colours are far apart (CIELAB), and a window screenshot shows them (pixels per class)
"""W10.3's colour tests (docs/w10-test-plan.md §2.2 W10.3).

  w10_pixels.py distinct <probe colours output> [<least ΔE>]
  w10_pixels.py shot <window.png> <probe colours output> [<min pixels per class>]

`distinct`: for both appearances, every pair of keyword, name, string and comment colours (and type name against
keyword, string and comment) is at least <least> apart as CIE76 ΔE in CIELAB (default 20: told apart at a glance,
not only side by side). `!=` between two NSColors, which the probe checks, would accept two near-identical reds.

`shot`: the probe (`probe colours`) prints `INFO: rgb <light|dark> <class> <r> <g> <b>`: each class's colour, resolved
in sRGB for the light and the dark appearance. This script converts the screenshot to sRGB with sips (the capture
is in the display's colour space), reads it as BMP, gives each pixel to the nearest class colour of the appearance
when it is within a small distance of it, and counts the pixels of each class.
It passes when, for the light or for the dark appearance, keywords, names (or type names), strings and comments
each have at least <min> pixels (default 30): every required class is visibly drawn in its own colour. Antialiased
text leaves only the cores of strokes at the exact colour, hence a count, not a share. Starting values (tolerance,
minimum) are tuned at the first GUI run (as screens.tsv's coordinates were), before the lock.
Prints one line per class and appearance; exit 1 when neither appearance passes.
"""
import os
import struct
import subprocess
import sys
import tempfile

TOLERANCE = 28          # per channel, 0–255
REQUIRED = ("keyword", "name", "string", "comment")
PAIRS = [("keyword", "name"), ("keyword", "string"), ("keyword", "comment"), ("name", "string"), ("name", "comment"),
         ("string", "comment"), ("type-name", "keyword"), ("type-name", "string"), ("type-name", "comment")]


def lab(rgb):
    def linear(c):
        c /= 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (linear(c) for c in rgb)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    return (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))


def delta_e(a, b):
    return sum((i - j) ** 2 for i, j in zip(lab(a), lab(b))) ** 0.5


def read_probe(probe):
    colours = {}
    for line in open(probe, encoding="utf-8"):
        parts = line.split()
        if len(parts) == 7 and parts[:2] == ["INFO:", "rgb"]:
            colours.setdefault(parts[2], {})[parts[3]] = tuple(int(v) for v in parts[4:7])
    if not colours:
        die("%s has no `INFO: rgb` lines (run the probe's colours section first)" % probe)
    return colours


def distinct(probe, least):
    colours, close = read_probe(probe), []
    for appearance, table in sorted(colours.items()):
        for a, b in PAIRS:
            if a in table and b in table:
                d = delta_e(table[a], table[b])
                print("%s %s: %s and %s are ΔE %.1f apart" % ("PASS" if d >= least else "FAIL", appearance, a, b, d))
                if d < least:
                    close.append("%s %s/%s ΔE %.1f" % (appearance, a, b, d))
            else:
                close.append("%s: no colour for %s or %s" % (appearance, a, b))
    if close:
        die("colours too close to tell apart at a glance (ΔE below %g): %s" % (least, "; ".join(close)))
    print("every required pair of class colours is at least ΔE %g apart, in both appearances" % least)


def die(message):
    print(message)
    sys.exit(1)


def read_bmp(path):
    data = open(path, "rb").read()
    if data[:2] != b"BM":
        die("%s is not a BMP" % path)
    offset = struct.unpack_from("<I", data, 10)[0]
    width, height = struct.unpack_from("<ii", data, 18)
    bits, compression = struct.unpack_from("<HI", data, 28)
    if bits not in (24, 32) or compression not in (0, 3):
        die("unsupported BMP: %d bits, compression %d" % (bits, compression))
    masks = (0x00FF0000, 0x0000FF00, 0x000000FF)
    if compression == 3:
        masks = struct.unpack_from("<III", data, 54)
    shift = lambda m: (m & -m).bit_length() - 1
    step = bits // 8
    row = (width * step + 3) & ~3
    pixels = []
    for y in range(abs(height)):
        base = offset + y * row
        for x in range(width):
            p = base + x * step
            if bits == 24:
                b, g, r = data[p], data[p + 1], data[p + 2]
            else:
                v = struct.unpack_from("<I", data, p)[0]
                r, g, b = ((v & m) >> shift(m) for m in masks)
            pixels.append((r, g, b))
    return pixels


def main():
    if len(sys.argv) in (3, 4) and sys.argv[1] == "distinct":
        distinct(sys.argv[2], float(sys.argv[3]) if len(sys.argv) == 4 else 20.0)
        return
    if len(sys.argv) not in (4, 5) or sys.argv[1] != "shot":
        print(__doc__)
        sys.exit(2)
    png, probe = sys.argv[2], sys.argv[3]
    least = int(sys.argv[4]) if len(sys.argv) == 5 else 30
    colours = read_probe(probe)
    with tempfile.TemporaryDirectory() as tmp:
        srgb, bmp = os.path.join(tmp, "s.png"), os.path.join(tmp, "s.bmp")
        profile = "/System/Library/ColorSync/Profiles/sRGB Profile.icc"
        for cmd in (["sips", "--matchTo", profile, png, "--out", srgb], ["sips", "-s", "format", "bmp", srgb, "--out", bmp]):
            if subprocess.run(cmd, capture_output=True).returncode != 0:
                die("sips failed: %s" % " ".join(cmd))
        pixels = read_bmp(bmp)
    passed = []
    for appearance, table in sorted(colours.items()):
        counts = dict.fromkeys(table, 0)
        for pixel in pixels:
            near = [(sum(abs(p - c) for p, c in zip(pixel, rgb)), name) for name, rgb in table.items()
                    if all(abs(p - c) <= TOLERANCE for p, c in zip(pixel, rgb))]
            if near:
                counts[min(near)[1]] += 1
        names = counts.get("name", 0) + counts.get("type-name", 0)
        ok = all((names if c == "name" else counts.get(c, 0)) >= least for c in REQUIRED)
        print("%s %s: %s" % ("PASS" if ok else "FAIL", appearance,
                             ", ".join("%s %d" % (c, counts.get(c, 0)) for c in sorted(counts))))
        if ok:
            passed.append(appearance)
    if not passed:
        die("the screenshot does not show keywords, names, strings and comments each in its colour (at least %d pixels each, ±%d per channel)" % (least, TOLERANCE))
    print("the screenshot shows every required class in its own colour (%s appearance)" % passed[0])


if __name__ == "__main__":
    main()
