import Orig
func run() -> Int {
    let v = Leaf().pad()
    v.with { _ in }
    Leaf().pad().frame().with { x in _ = x }
    _ = Leaf().task { }
    let n = load("a")
    return n + now()
}
