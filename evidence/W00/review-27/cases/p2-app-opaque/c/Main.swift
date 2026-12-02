import Wrap
extension V {
    func card() -> some V { self }
    func tile() -> some V { Leaf() }
}
struct Maker {
    static func one() -> some V { Leaf() }
    static func two() -> some V { Leaf() }
    func three() -> some V { Leaf() }
    func four() -> some V { Leaf() }
}
func run() {
    let c = Leaf().card()
    let t = Leaf().tile()
    let s1 = Maker.one()
    let s2 = Maker.two()
    let m3 = Maker().three()
    let m4 = Maker().four()
    t.with { _ in }
    s2.with { _ in }
    m4.with { _ in }
    _ = (c, t, s1, s2, m3, m4)
}
