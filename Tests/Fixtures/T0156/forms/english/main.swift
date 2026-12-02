import Foundation
import SwiftUI

let books = [Book(title: "abc", pageCount: 7, tags: [Tag(name: "xy")])]
print(Style.allCases.map(\.rawValue))
print("a b  c".split(whereSeparator: \.isWhitespace).count)
print(zzProbe(\CGPoint.y))
let across: KeyPath<CGPoint, CGFloat> = \.x
print(zzProbe(across))
print(books.map(\.title.count))
print(books.map(\.tags.first?.name.count))
print(books.map(\.tags[0].name))
print(books.map(\.pageCount), books.map(\Book.title))
var values = EnvironmentValues()
values[keyPath: \.layoutDirection] = .rightToLeft
print(values.layoutDirection == .rightToLeft)
print(books.map(\.self).count)
