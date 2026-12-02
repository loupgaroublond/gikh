private protocol Makeable { init() }
struct Box: Makeable { var n = 0 }
extension Makeable {
    init(for n: Int) { self.init() }
}
print(Box(for: 3).n, memory())
