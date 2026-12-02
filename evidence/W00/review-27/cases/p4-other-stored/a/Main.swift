import Orig
struct S: Ident {
    let id: Int
    let other: Int
}
func use(s: S) -> Int { s.id }
