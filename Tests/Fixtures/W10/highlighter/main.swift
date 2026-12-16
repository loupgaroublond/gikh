// name: W10.3 highlighter driver: prints the class and scalar range of every token the Yiddish highlighter finds
// Locked test of W10.3 (docs/w10-test-plan.md §2.2), written before the W10 implementation by the tests author.
// Mode A (English). scripts/examples/check-w10.sh converts it with `gikh to-yiddish` (the viewer's project dictionary,
// module GikhViewer) together with the generated Cases.swift (`keywordText`: Examples/viewer/Resources/Keywords.txt;
// `cases`: the texts of cases.txt and of the app's own .gikh files), then builds it with `gikh compile` together with
// Examples/viewer/Sources/SyntaxHighlighter.gikh and KeywordList.gikh. So the code under test is the committed Yiddish
// highlighter, and this driver calls it by the names the tool gives the app's English names.
// It uses only what the app itself uses from the libraries (ביבליאָטעק wraps only that): no command line, no files.
// Output: "case" before each text, then one line per token: <class> <first scalar> <scalar after the last>; "end".
// The class names are fixed here, so the golden does not depend on how the app spells its classes in Yiddish.
import Foundation

let highlighter = SyntaxHighlighter(keywords: KeywordList.words(in: keywordText))

func describe(_ kind: TokenKind) -> String {
    switch kind {
    case .keyword: "keyword"
    case .typeName: "typeName"
    case .name: "name"
    case .string: "string"
    case .comment: "comment"
    case .number: "number"
    case .punctuation: "punctuation"
    case .marker: "marker"
    }
}

for text in cases {
    print("case")
    let positions = Array(text.unicodeScalars.indices)
    var start = 0
    for token in highlighter.tokens(in: text) {
        // The scalars the token's range holds. The search starts at the previous token's first scalar, so a token
        // that starts earlier, overlaps or is empty shows up as an overlap or as -1 and fails the comparison.
        var first = -1
        var last = -1
        for offset in start..<positions.count {
            if token.range ~= positions[offset] {
                if first < 0 { first = offset }
                last = offset
            } else if first >= 0 {
                break
            }
        }
        print(describe(token.kind), first, last + 1)
        if first >= 0 { start = first }
    }
}
print("end")
