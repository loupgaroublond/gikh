import Foundation
import SwiftData

extension ModelConfiguration {
    public init(schema: Schema) {
        Swift.print("own")
        self.init(nil, schema: schema, isStoredInMemoryOnly: true)
    }
}
