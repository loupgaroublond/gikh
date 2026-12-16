// Task 0169, reproduction R7 (KEYPATH-AS-FUNCTION): charts WeatherStore:74, `.mapValues(\.count)` written in
// English and through the library's wrapper `Array.צאָל` (Mode C writes `\.צאָל`). Built against the
// workspace's library at -Onone and at -O (see output-Onone.txt, output-O.txt).
import _גיך

enum Condition: String, CaseIterable { case sunny, cloudy, rain }
struct Reading { let condition: Condition; let day: Int }

let readings: [Reading] = (0..<500).map { Reading(condition: Condition.allCases[($0 * 7 + $0 / 3) % 3], day: $0) }

// The line of charts, both ways.
let english = Dictionary(grouping: readings, by: \.condition).mapValues(\.count)
let yiddish = Dictionary(grouping: readings, by: \.condition).mapValues(\.צאָל)
print("R7 values equal:", english == yiddish, english.sorted { $0.key.rawValue < $1.key.rawValue }.map { "\($0.key)=\($0.value)" })

// Edge cases: empty groups, one element, many.
for n in [0, 1, 2, 1000] {
    let xs = Array(readings.prefix(n))
    let e = Dictionary(grouping: xs, by: \.condition).mapValues(\.count)
    let y = Dictionary(grouping: xs, by: \.condition).mapValues(\.צאָל)
    print("R7 n=\(n) equal:", e == y)
}

// Contrast: as a VALUE the two key paths are different objects (the reason plain KEYPATH stays unlisted).
let kpE: KeyPath<[Reading], Int> = \.count, kpY: KeyPath<[Reading], Int> = \.צאָל
print("R7 as values: key paths equal:", kpE == kpY, "values equal:", readings[keyPath: kpE] == readings[keyPath: kpY])
