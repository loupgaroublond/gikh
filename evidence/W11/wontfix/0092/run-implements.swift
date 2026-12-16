// Behaviour of attempt 2: generic code that needs Identifiable reaches the Yiddish member.
struct P: Identifiable {
    @_implements(Identifiable, ID) typealias אײַדיטיפּ = Int
    @_implements(Identifiable, id) var אײַדי: Int { print("אײַדי ran"); return 7 }
}
func g<T: Identifiable>(_ t: T) -> T.ID { t.id }
print(g(P()))
