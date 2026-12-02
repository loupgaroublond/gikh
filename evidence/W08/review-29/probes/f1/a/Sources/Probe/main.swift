private struct Setup { var n = 0 }
extension Setup {
    init(for n: Int) { self.init(n: n) }
}
print(Setup(for: 3).n, memory())
