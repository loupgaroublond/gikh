import Foundation
import CoreGraphics

struct Box { var w: Int; var h: Int }

func f(_ bounds: CGRect) -> CGFloat {
    let p = CGPoint(x: bounds.midX, y: bounds.midY)
    var q = CGPoint(
        x: bounds.minX,
        y: bounds.minY)
    q.y = p.y + 1
    let k = \CGPoint.y
    let r = NSRange(location: 0, length: 3)
    let r2 = NSRange(
        location: 1,
        length: 2)
    let s = CGSize(width: bounds.width, height: bounds.height)
    let b = Box(w: 1, h: 2)
    let z = q[keyPath: k] + CGFloat(r.length + r2.location) + s.width + CGFloat(b.w)
    let points = [p, q].map(\.x)
    mutate(&q.x)
    return z + points[0]
}

func mutate(_ v: inout CGFloat) { v += 1 }
