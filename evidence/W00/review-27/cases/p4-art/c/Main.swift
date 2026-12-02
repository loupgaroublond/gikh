import Wrap
struct Pane: Ident {
    let id: Int
}
final class Node: Ident {
    let id: Int = 1
}
func use(p: Pane, n: Node) -> Int { p.אײַדי + n.אײַדי }
