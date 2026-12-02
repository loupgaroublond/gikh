import SwiftUI

extension Color {
    enum Brand {
        static let primary = Color.red
    }
    struct Shade { var level = 1 }
    static let (dawn, dusk) = (Color.orange, Color.purple)
    static let accent2 = Color.blue
}

struct V: View {
    var title = ""
    var body: some View {
        Text(title)
            .font(Font.title)
            .foregroundStyle(Color.Brand.primary)
            .background(Color.dawn)
            .tint(Color.accent2)
            .onAppear { _ = Color.Shade(level: 2) }
    }
}
