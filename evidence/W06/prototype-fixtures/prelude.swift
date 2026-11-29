// Stands in for ביבליאטעק in the W06.3 build: Yiddish names for the two Swift symbols the fixture uses.
typealias ״גאנץ = Int

extension Sequence {
    @_transparent func מאפע<T>(_ transform: (Element) throws -> T) rethrows -> [T] {
        try self.map(transform)
    }
}
