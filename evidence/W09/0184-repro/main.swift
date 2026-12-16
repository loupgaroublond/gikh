import _גיך
import _גיך_ו_י
import _אַפּ_כּלים
import AppKit

import Foundation
import CoreGraphics

// R1: a compound assignment and a read through the dictionary subscript with a default
var calls = 0
@MainActor func zero() -> Int { calls += 1; return 0 }
@MainActor func r1(_ yiddish: Bool) -> String {
    calls = 0
    var d: [String: Int] = ["x": 5]
    if yiddish {
        d["a", געװײנטלעך: zero()] += 1; d["a", געװײנטלעך: zero()] += 1; d["x", געװײנטלעך: zero()] += 1
        let r = d["b", געװײנטלעך: zero()] + d["x", געװײנטלעך: zero()]
        return "d=\(d.sorted { $0.key < $1.key }) read=\(r) defaultCalls=\(calls)"
    } else {
        d["a", default: zero()] += 1; d["a", default: zero()] += 1; d["x", default: zero()] += 1
        let r = d["b", default: zero()] + d["x", default: zero()]
        return "d=\(d.sorted { $0.key < $1.key }) read=\(r) defaultCalls=\(calls)"
    }
}
print("R1 English:", r1(false)); print("R1 Yiddish:", r1(true)); print("R1 same:", r1(false) == r1(true))

// R2: rounded through the FloatingPoint wrapper against Double.rounded, every rule, awkward values
let values: [Double] = [0, -0.0, 0.5, -0.5, 1.5, -1.5, 2.5, -2.5, 1e300, -1e-310, .infinity, -.infinity, .nan, -.nan,
    Double(bitPattern: 0x7FF4000000000001), .ulpOfOne, .greatestFiniteMagnitude, 4503599627370495.5, -7.49999]
let rules: [FloatingPointRoundingRule] = [.toNearestOrAwayFromZero, .toNearestOrEven, .up, .down, .towardZero, .awayFromZero]
var r2bad = 0, r2n = 0
for v in values { for r in rules { r2n += 1; if v.rounded(r).bitPattern != v.אָפּגעקײַלעכט(r).bitPattern { r2bad += 1 } } }
print("R2 compared \(r2n) roundings, bit patterns differing: \(r2bad)")

// R3: CGPoint from CGFloat through the Double wrapper against the memberwise initialiser
let cgs: [CGFloat] = [0, -0.0, 1.0/3.0, .nan, CGFloat(Double(bitPattern: 0x7FF4000000000001)), .infinity, -.infinity, CGFloat(Double.leastNonzeroMagnitude), .greatestFiniteMagnitude]
var r3bad = 0
for a in cgs { for b in cgs {
    let p = CGPoint(x: a, y: b), q = CGPoint(איקס: a, איגרעק: b)
    if p.x.native.bitPattern != q.x.native.bitPattern || p.y.native.bitPattern != q.y.native.bitPattern { r3bad += 1 }
} }
print("R3 compared \(cgs.count * cgs.count) points, bit patterns differing: \(r3bad); CGFloat.NativeType is Double: \(CGFloat.NativeType.self == Double.self)")

// R4: Collection.count through the protocol wrapper on a Substring (WITNESS-DISPATCH)
let s = "אַ בי צע 🇮🇱 e\u{301} x"
var r4bad = 0
for w in s.split(separator: " ") { if w.count != w.צאָל { r4bad += 1 } }
print("R4 substrings whose count differs: \(r4bad)")

// R5: the key path of the wrapper property is another key path (KEYPATH, task 0169)
let kpA = \[Int].count, kpC = \[Int].צאָל
print("R5 values equal:", [1,2,3][keyPath: kpA] == [1,2,3][keyPath: kpC], "key paths equal:", kpA == kpC as AnyKeyPath)

// R6: OBJC-INIT, the wrappers' initialisers send the same initialiser to an object of the same class
let mA = NSMutableAttributedString(string: "abc", attributes: [.font: NSFont.systemFont(ofSize: 12)])
let mC = NSMutableAttributedString(שטריקל: "abc", אַטריבוטן: [.font: NSFont.systemFont(ofSize: 12)])
print("R6 classes:", String(describing: type(of: mA)), String(describing: type(of: mC)), "equal:", mA.isEqual(to: mC))
let fA = FileWrapper(regularFileWithContents: Data("xyz".utf8)), fC = FileWrapper(רעגולער־טעקע־מיט־אינהאַלטן: Data("xyz".utf8))
print("R6 file wrappers:", type(of: fA), type(of: fC), fA.regularFileContents == fC.regularFileContents, fA.isRegularFile == fC.isRegularFile)
