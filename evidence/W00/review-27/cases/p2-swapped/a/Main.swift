import Orig
func run() {
    let a = Leaf().pad()
    let b = Leaf().frame()
    a.with { _ in }
    _ = b
}
