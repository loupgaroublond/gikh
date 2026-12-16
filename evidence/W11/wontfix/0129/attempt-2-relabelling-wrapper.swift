// Compiles, but it is a new function with a different result type, not a rename (README).
extension Sequence {
    func ענומערירט() -> [(פֿאַררוקונג: Int, עלעמענט: Element)] {
        enumerated().map { (פֿאַררוקונג: $0.offset, עלעמענט: $0.element) }
    }
}
func f(_ a: [String]) {
    for (פֿאַררוקונג: i, עלעמענט: x) in a.ענומערירט() { print(i, x) }
    let w: EnumeratedSequence<[String]> = a.ענומערירט()
}
