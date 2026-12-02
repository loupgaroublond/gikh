import Foundation

let shelves = [Shelf(count: 5, y: 1)]
print(shelves.map(\.count), shelves.map(\Shelf.y))
print(["ab"].map(\.count))
print(zzProbe(\CGPoint.y), zzProbe(\Shelf.y))
