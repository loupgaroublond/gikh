import Orig
func run() -> Int {
    _ = Leaf().task { }
    let n = load("a")
    let m = load("b", options: [1])
    return n + m
}
