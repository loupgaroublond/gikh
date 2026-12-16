// Task 0092: a Yiddish `id`. A forwarding member on Identifiable and a conformer that declares only `אײַדי`.
typealias אײַדענטיפֿיצירבאַר = Identifiable
extension Identifiable { var אײַדי: ID { id } }

struct P: אײַדענטיפֿיצירבאַר {
    let אײַדי: Int
}
