import Foundation
import SwiftData

extension ModelConfiguration {
    public init(isStoredInMemoryOnly: Int) {
        Swift.print("own")
        self.init(nil, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly != 0)
    }
}
