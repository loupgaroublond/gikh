enum Side { case leading, custom(Int) }
extension Side { var גליקלעך: Int? { if case .custom(let n) = self { n } else { nil } } }
func f(_ s: Side) -> Int { switch s { case .גליקלעך: return 1; case .leading: return 2 } }
