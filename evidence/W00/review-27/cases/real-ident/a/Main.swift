import Foundation
final class Pane: Identifiable {
    let id = UUID()
}
struct Row: Identifiable {
    let id: UUID
}
func use(p: Pane, r: Row) -> Bool { p.id == r.id }
