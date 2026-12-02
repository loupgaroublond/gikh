protocol Shape {
    var body: Int { get }
}
extension Shape {
    var body: Int { 1 }
}
struct Holder {
    var name: String
    subscript<T>(keyPath kp: KeyPath<Holder, T>) -> String { "own" }
}
