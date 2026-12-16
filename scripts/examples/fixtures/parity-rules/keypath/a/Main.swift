// Mode A of a made-up app (task 0169): line 4 passes a key-path literal as a function, line 5 forms a key path value, line 7 captures one in an autoclosure; on line 9 only Mode C, on line 10 only Mode A forms a value as well.
extension Array { var size: Int { count } }
let xs = [1, 2, 3]
func lengths(_ all: [[Int]]) -> [Int] { all.map(\.count) }
func path() -> KeyPath<[Int], Int> { \.count }
@inline(never) func show(_ s: @autoclosure () -> String) -> String { s() }
func shown() -> String { let kp = \[Int].count; return show("\(kp)") }
func k(_ p: KeyPath<[Int], Int>) -> [Int] { [] }
func onlyC(_ a: [[Int]]) -> [Int] { a.map(\.count) }
func onlyA(_ a: [[Int]]) -> [Int] { a.map(\.count) + k(\.count) }
