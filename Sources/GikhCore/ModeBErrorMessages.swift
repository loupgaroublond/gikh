// The one-line messages `gikh fmt` and `gikh verify` print for lexer errors.
// Specification: docs/fmt-and-verify.md §6.3.

extension ModeBError {
    /// The message for this error, without position: `bidi marker LRI inside a token`,
    /// `invisible character U+FEFF in code`, `unterminated string literal`, … (§6.3, exactly).
    public var message: String {
        switch self {
        case .markerInsideToken(let marker, _):
            return "bidi marker \(BidiMarker.name(marker)) inside a token"
        case .forbiddenCharacter(let scalar, _):
            return "invisible character \(ScalarName.codePoint(scalar)) in code"
        case .unexpectedCharacter(let scalar, _):
            return "unexpected character \(ScalarName.codePoint(scalar)) in code"
        case .unterminatedString: return "unterminated string literal"
        case .unterminatedBlockComment: return "unterminated block comment"
        case .unterminatedRegex: return "unterminated regex literal"
        case .unterminatedBacktick: return "unterminated backticked name"
        case .backslashInterpolation: return "\\( in a string; Mode B writes interpolation as /("
        case .unrepresentableSlashParen: return "/( in string text cannot be written in Mode B"
        case .slashFormsComment: return "operator would form a comment delimiter in Mode C"
        }
    }

    /// The position the case carries (its `position` or `start`).
    public var position: TextPosition {
        switch self {
        case .markerInsideToken(_, let position), .forbiddenCharacter(_, let position),
            .unexpectedCharacter(_, let position), .backslashInterpolation(let position),
            .unrepresentableSlashParen(let position), .slashFormsComment(let position):
            return position
        case .unterminatedString(let start), .unterminatedBlockComment(let start), .unterminatedRegex(let start),
            .unterminatedBacktick(let start):
            return start
        }
    }

    /// The same error with its position replaced by `transform(position)`.
    func mappingPosition(_ transform: (TextPosition) -> TextPosition) -> ModeBError {
        switch self {
        case .markerInsideToken(let marker, let p): return .markerInsideToken(marker: marker, position: transform(p))
        case .forbiddenCharacter(let scalar, let p): return .forbiddenCharacter(scalar: scalar, position: transform(p))
        case .unexpectedCharacter(let scalar, let p): return .unexpectedCharacter(scalar: scalar, position: transform(p))
        case .unterminatedString(let p): return .unterminatedString(start: transform(p))
        case .unterminatedBlockComment(let p): return .unterminatedBlockComment(start: transform(p))
        case .unterminatedRegex(let p): return .unterminatedRegex(start: transform(p))
        case .unterminatedBacktick(let p): return .unterminatedBacktick(start: transform(p))
        case .backslashInterpolation(let p): return .backslashInterpolation(position: transform(p))
        case .unrepresentableSlashParen(let p): return .unrepresentableSlashParen(position: transform(p))
        case .slashFormsComment(let p): return .slashFormsComment(position: transform(p))
        }
    }
}

extension BidiMarker {
    /// `RLM`, `LRI`, `RLI`, `FSI` or `PDI`; any other scalar as `U+XXXX`.
    static func name(_ scalar: Unicode.Scalar) -> String {
        switch scalar {
        case rlm: return "RLM"
        case lri: return "LRI"
        case rli: return "RLI"
        case fsi: return "FSI"
        case pdi: return "PDI"
        default: return ScalarName.codePoint(scalar)
        }
    }
}

enum ScalarName {
    /// `U+` and the scalar's value in uppercase hexadecimal, at least four digits.
    static func codePoint(_ scalar: Unicode.Scalar) -> String {
        "U+" + hexDigits(scalar)
    }

    /// The scalar's value in uppercase hexadecimal, at least four digits.
    static func hexDigits(_ scalar: Unicode.Scalar) -> String {
        let hex = String(scalar.value, radix: 16, uppercase: true)
        return String(repeating: "0", count: max(0, 4 - hex.count)) + hex
    }
}
