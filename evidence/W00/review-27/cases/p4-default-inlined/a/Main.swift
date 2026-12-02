import Orig
struct S: Two {
    let name: String
    let raw: String
}
func use(s: S) -> String { s.name }
