import Foundation
final class Pane: Identifiable {
    let אײַדי = UUID()
}
struct Row: Identifiable {
    let id: UUID
}
func use(p: Pane, r: Row) -> Bool { p.אײַדי == r.אײַדי }
