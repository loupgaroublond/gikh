func positions(_ text: String) -> [String.UnicodeScalarView.Index] {
    return Array(text.unicodeScalars.indices) + [text.unicodeScalars.endIndex]
}
