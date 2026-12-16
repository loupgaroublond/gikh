enum Side { case leading, custom(Int) }
extension Side {
    static func גליקלעך(_ n: Int) -> Side { .custom(n) }
    static func ~= (p: (Int) -> Side, v: Side) -> Bool { false }
}
func f(_ s: Side) -> Int { switch s { case .גליקלעך(_): return 1; case .leading: return 2 } }
