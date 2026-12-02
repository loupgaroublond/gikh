import Foundation

func kind(_ v: Double) -> String { "Double" }
func kind(_ v: CGFloat) -> String { "CGFloat" }
let p = CGPoint(x: 1, y: 2)
print(kind(p.x))
let xs = [p.x, 2.5]
print(xs is [Double])
