// Task 0146: the same calls as real/english.swift through ביבליאָטעק, and no English call of the two originals
// (one direct reference in this module would make the compiler emit the descriptors here and hide the bug).
import ביבליאָטעק

@MainActor func tagged() -> some ״בליק { ״טעקסט("a").עטיקעט(1, אַרײַנרעכענען־אָפּציאָנעל: true) }
@MainActor func tasked() -> some ״בליק { ״טעקסט("a").אויפֿגאַבע { } }
@MainActor func both() -> some ״בליק { ״טעקסט("a").עטיקעט("b").אויפֿגאַבע(פֿאָרצוג: .background) { } }
print(type(of: tagged()))
print(type(of: tasked()))
print(type(of: both()))
