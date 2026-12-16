// Task 0094: framework enum cases under Yiddish names, as forwarding statics (the only form a library can add).
enum Side { case leading, trailing }
enum Result2 { case failure, success(Int) }
extension Side {
    static var פֿאָרנדיק: Side { .leading }
    static var נאָכפֿאָלגנדיק: Side { .trailing }
}
extension Result2 {
    static func גליקלעך(_ n: Int) -> Result2 { .success(n) }
}

func exhaustive(_ s: Side) -> Int {
    switch s {                    // no `default`, as in a switch over a framework enum
    case .פֿאָרנדיק: return 1
    case .נאָכפֿאָלגנדיק: return 2
    }
}

func payload(_ r: Result2) -> Int {
    if case .גליקלעך(let n) = r { return n }
    return 0
}
