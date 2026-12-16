struct Box {
    var n: Int
    init(for n: Int) { self.n = n }
}
struct Release {
    var v: Int
    init(version: Int) { v = version }
}
let b: Box = .init(for: 3)
let r: Release = .init(version: 2)
print(b.n, r.v)
