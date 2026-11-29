// W07.8: runs the English calls and the same calls written with the Yiddish names of ביבליאָטעק, and checks
// that both give the same values. With `import ביבליאָטעק` the English calls must still compile and resolve to
// the originals (D-0057 item 1); the Yiddish calls must compile at all (items 1-3).
import ביבליאָטעק
import englishcalls
import classstatics

let file = FileManager.default.temporaryDirectory
    .appendingPathComponent("gikh-w07-8-\(ProcessInfo.processInfo.processIdentifier).txt")
do {
    try "a b\u{05E9}\n".write(to: file, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(at: file) }
    englishViews()
    yiddishViews()
    let english = try englishValues(file) + englishClassStatics()
    let yiddish = try yiddishValues(file) + yiddishClassStatics()
    guard english == yiddish, english.count == yiddish.count else {
        for (index, pair) in zip(english, yiddish).enumerated() where pair.0 != pair.1 {
            print("value \(index + 1) differs: English \(pair.0), Yiddish \(pair.1)")
        }
        print("FAIL: \(english.count) English values, \(yiddish.count) Yiddish values")
        exit(1)
    }
    print("calls: \(english.count) values equal in English and Yiddish")
} catch {
    print("FAIL: \(error)")
    exit(1)
}
