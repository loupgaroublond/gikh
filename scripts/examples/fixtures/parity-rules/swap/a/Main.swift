struct Reading { let city: Int, month: Int }
func pick(_ r: Reading) -> Int { r.month }
func use() -> Int { pick(Reading(city: 1, month: 2)) }
