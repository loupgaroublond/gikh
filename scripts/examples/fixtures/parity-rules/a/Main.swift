// Mode A of a made-up app (task 0184): own names declared in a `let` list and a generic parameter; line 10 keeps the names of `case a, b, c` read.
struct Reading { let city: String, month: Int }
struct Card<Content: Equatable>: Equatable { let content: Content }
func describe(_ reading: Reading) -> Int { reading.month + reading.city.count }
func make() -> Card<Int> { Card(content: Reading(city: "a", month: 2).month) }
func flip(_ value: Int) -> Int { -value }
func keep(_ value: Int) -> Int { value }
func use() -> Int { keep(describe(Reading(city: "b", month: 3))) + make().content }
enum Shelf { case all, favorites, long }
func pick() -> Shelf { .favorites }
