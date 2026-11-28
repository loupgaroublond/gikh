@_exported import SwiftUI

public typealias ״אפ = App
public typealias ״בליק = View
public typealias ״טעקסט = Text
public typealias ״יעדער־בליק = AnyView
public typealias ״פענצטער־גרופע = WindowGroup

extension App {
    @MainActor @_transparent public static func הויפט() { main() }
}

extension View {
    @_transparent public func אויספולונג(_ לענג: CGFloat) -> some View { padding(לענג) }
}
