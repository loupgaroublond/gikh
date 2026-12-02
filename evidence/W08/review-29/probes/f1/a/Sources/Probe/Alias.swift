import Foundation
import SwiftData

private typealias Setup = ModelConfiguration
func memory() -> Bool { Setup(isStoredInMemoryOnly: true).isStoredInMemoryOnly }
