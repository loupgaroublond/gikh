import Orig
struct S: Named {
    let name: String
}
func use(s: S) -> String { s.name }
