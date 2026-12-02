import SwiftUI

extension Color {
    enum Weight { case heavy }
    struct Brand { struct Inner {} }
}
extension Color.Resolved {
    struct Stroke {}
}
let own = Color.Weight.heavy
let framework = Font.Weight.bold
let inner = Color.Brand.Inner()
let stroke = Color.Resolved.Stroke()
let design = Font.Design.rounded
print(own, framework, inner, stroke, design, Font.Width.condensed)
