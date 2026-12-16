struct Box { var n = 0 }
protocol Made { init(for n: Int) }
extension Box {
    init(for n: Int) { print("box", n); self.init(n: n) }
    static func again() -> Box { Self(for: 8) }
    static func again2() -> Box { Self.init(for: 9) }
    init(twice n: Int) { self.init(for: n * 2) }
}
extension Box: Made {}
func make<M: Made>(_ kind: M.Type) -> M { M(for: 10) }
_ = Box(for: 1)
_ = Box.init(for: 2)
let b: Box = .init(for: 3); _ = b
_ = Box.self.init(for: 4)
let k = Box.self; _ = k.init(for: 5)
print([6, 7].map(Box.init(for:)).map(\.n))
_ = Box.again(); _ = Box.again2(); _ = make(Box.self); _ = Box(twice: 11)
let f: (Int) -> Box = Box.init(for:); _ = f(12)
let o: Box? = .init(for: 13); _ = o
print("done")
