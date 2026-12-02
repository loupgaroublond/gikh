import SwiftData
protocol MemoryMakeable { init(isStoredInMemoryOnly: Bool) }
extension MemoryMakeable {
    init(for kind: Item.Type) {
        print("own")
        self.init(isStoredInMemoryOnly: true)
    }
}
