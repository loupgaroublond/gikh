import Foundation
import SwiftData

extension ModelConfiguration {
    public init(_ name: String, isStoredInMemoryOnly: Bool) {
        Swift.print("own")
        self.init(Optional.some(name), schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly)
    }
}
