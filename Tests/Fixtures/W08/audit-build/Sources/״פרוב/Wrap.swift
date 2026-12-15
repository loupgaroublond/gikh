@_exported import Foundation

public typealias ״אַדרעס = Foundation.URL

extension Foundation.URL {
    public var װעג: Swift.String {
        @_transparent get {
            self.path
        }
    }
}
