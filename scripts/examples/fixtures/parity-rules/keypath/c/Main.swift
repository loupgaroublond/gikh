// Mode C of the made-up app (task 0169): both key paths name the wrapper-like `size`, not the original `count`.
extension Array { var size: Int { count } }
let xs = [1, 2, 3]
func lengths(_ all: [[Int]]) -> [Int] { all.map(\.size) }
func path() -> KeyPath<[Int], Int> { \.size }
@inline(never) func show(_ s: @autoclosure () -> String) -> String { s() }
func shown() -> String { let kp = \[Int].size; return show("\(kp)") }
func k(_ p: KeyPath<[Int], Int>) -> [Int] { [] }
func onlyC(_ a: [[Int]]) -> [Int] { a.map(\.size) + k(\.size) }
func onlyA(_ a: [[Int]]) -> [Int] { a.map(\.size) }
