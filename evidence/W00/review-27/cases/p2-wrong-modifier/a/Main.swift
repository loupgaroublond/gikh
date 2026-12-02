import Orig
func run() {
    Leaf().pad().with { _ in }
    let v = Leaf().pad()
    v.with { _ in }
}
