struct Recipe: Identifiable {
    var id: Int
    var name: String
}
extension Recipe {
    init(id: Double) { self = Recipe(id: Int(id), name: "x") }
}
