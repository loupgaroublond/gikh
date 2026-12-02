import SwiftUI
import Lib
nonisolated(unsafe) var calls = 0
func d0() -> Int { calls += 1; return 0 }
func count(_ body: (inout [String: Int]) -> Void, present: Bool) -> Int {
    var d: [String: Int] = present ? ["k": 5] : [:]
    calls = 0; body(&d); return calls
}
for present in [false, true] {
    print("present=\(present) += :",
      "original", count({ $0["k", default: d0()] += 1 }, present: present),
      "get/set", count({ $0["k", gs: d0()] += 1 }, present: present),
      "get/set/_modify", count({ $0["k", gsm: d0()] += 1 }, present: present),
      "get/_modify", count({ $0["k", gm: d0()] += 1 }, present: present))
    print("present=\(present) =  :",
      "original", count({ $0["k", default: d0()] = 1 }, present: present),
      "get/set", count({ $0["k", gs: d0()] = 1 }, present: present),
      "get/set/_modify", count({ $0["k", gsm: d0()] = 1 }, present: present),
      "get/_modify", count({ $0["k", gm: d0()] = 1 }, present: present))
    print("present=\(present) read:",
      "original", count({ _ = $0["k", default: d0()] }, present: present),
      "get/set", count({ _ = $0["k", gs: d0()] }, present: present),
      "get/set/_modify", count({ _ = $0["k", gsm: d0()] }, present: present))
}
// Copies: does append through the subscript keep the array's buffer?
func base(_ a: [Int]) -> UnsafeRawPointer? { a.withUnsafeBufferPointer { UnsafeRawPointer($0.baseAddress) } }
func moved(_ body: (inout [String: [Int]]) -> Void) -> Bool {
    var a: [Int] = []; a.reserveCapacity(64); a.append(1)
    var d = ["k": a]; a = []
    let before = base(d["k"]!)
    body(&d)
    return base(d["k"]!) != before
}
print("append copies the buffer:",
  "original", moved { $0["k", default: []].append(2) },
  "get/set", moved { $0["k", gs: []].append(2) },
  "get/set/_modify", moved { $0["k", gsm: []].append(2) },
  "get/_modify", moved { $0["k", gm: []].append(2) })
func movedA(_ body: (inout [[Int]]) -> Void) -> Bool {
    var a: [Int] = []; a.reserveCapacity(64); a.append(1)
    var d = [a]; a = []
    let before = base(d[0]); body(&d); return base(d[0]) != before
}
print("array element append copies:", "original", movedA { $0[0].append(2) }, "get/set", movedA { $0[gs: 0].append(2) }, "get/set/_modify", movedA { $0[gsm: 0].append(2) })
// Binding: get and set counts
var gets = 0, sets = 0
var store = 0
let b = Binding<Int>(get: { gets += 1; return store }, set: { sets += 1; store = $0 })
func gs(_ f: () -> Void) -> String { gets = 0; sets = 0; f(); return "\(gets)g\(sets)s" }
print("binding += :", "original", gs { b.wrappedValue += 1 }, "get/set", gs { b.wertGS += 1 }, "get/set/_modify", gs { b.wertGSM += 1 })
print("binding =  :", "original", gs { b.wrappedValue = 1 }, "get/set", gs { b.wertGS = 1 }, "get/set/_modify", gs { b.wertGSM = 1 })
UserDefaults.stGSM.toggle(); UserDefaults.stGSM.toggle()
print("static ok")
