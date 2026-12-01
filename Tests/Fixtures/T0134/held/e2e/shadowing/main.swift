struct Recipe: Identifiable {
    var id: Int
    func pick(other: Int?) -> Int {
        guard let id = other, id > 100 else { return -1 }
        return id
    }
    func match(other: Int?) -> Int {
        switch other {
        case let id? where id > 100: return id
        default: return -1
        }
    }
    func check(other: Int?) -> Int {
        if let id = other, id > 100 { return id }
        return id
    }
    func attempt(other: Int?) -> Int {
        do { try run() } catch {
            if let error = other, error > 100 { return error }
        }
        return 0
    }
}
func run() throws {}
let r = Recipe(id: 1)
print(r.pick(other: 500), r.match(other: 500), r.check(other: 500), r.attempt(other: 500))
