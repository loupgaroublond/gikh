import Foundation

func span(_ part: Range<String.Index>, _ text: String) -> NSRange {
    return NSRange(part, in: text)
}
