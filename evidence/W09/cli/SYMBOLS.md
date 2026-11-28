# Framework symbols used by the sources

Grouped by module. Labels are written as in the source. "(on X)" names the type a member is used on.

## Swift standard library (includes the _StringProcessing regex types)

### Types and protocols
`Int`, `Bool`, `String`, `Substring`, `Character`, `Array`, `Dictionary`, `Optional`, `Error`, `Equatable`, `Hashable`, `Codable`, `Sequence`, `CaseIterable`, `RawRepresentable` (through `String` raw values), `Regex`, `Regex<AnyRegexOutput>`, `AnyRegexOutput`, `UTF8`, `ObjCBool` (declared in Foundation, used for `isDirectory:`).

### Functions
`print(_:)`, `print(_:terminator:)`, `max(_:_:)`, `preconditionFailure(_:)`, `String(decoding:as:)`, `String(data:encoding:)` (Foundation), `String.init(_:)` on `Substring`, `Array(_:)`, `Data(_:)` (Foundation).

### Initializers
`String(decoding:as:)`, `String(_:)` (from `Substring` and `Character`), `Array(_:)`, `Regex(_:)` (dynamic, throws).

### Methods
On `String`: `split(whereSeparator:)`, `split(_:)` with closure, `prefix(_:)`, `uppercased()`, `lowercased()`, `contains(_:)`, `components(separatedBy:)` (Foundation), `ranges(of:)`, `replacing(_:with:)`, `matches(of:)`, `firstMatch(of:)`, `replacingOccurrences(of:with:options:)` (Foundation).
On `Character`: `uppercased()`, `lowercased()`.
On `Array`/`Sequence`: `map(_:)`, `sorted(by:)` (trailing closure), `sort(by:)` (trailing closure), `max()`, `first(where:)` (trailing closure), `filter(_:)`, `append(_:)`, `removeLast()`, `joined(separator:)`, `prefix(_:)`.
On `Dictionary`: subscript with `default:`, iteration as `(key, value)` pairs.
On `Regex`: `ignoresCase()`.
On `Regex.Match`: `output`, subscript `output[1]`.
On `AnyRegexOutput.Element`: `substring`.

### Properties
On `String`: `count`, `isEmpty`, `utf8`, `capitalized` (Foundation).
On `Character`: `isLetter`, `isNumber`, `isWhitespace`, `isNewline`.
On `Array`: `count`, `last`, `isEmpty`.
On `Substring`: `count`.
On `CaseIterable`: `allCases`.
On `RawRepresentable`: `rawValue`.
On key paths: `\.count`, `\.rawValue`, `\.isWhitespace`.

### Operators and literals
`+=`, `==`, `!=`, `<`, `>`, `&&`, `||`, `!`, `??`, `...`/`..<` ranges (`200..<300`), `~=` implicit, regex literals `#/…/#`, raw string `#"…"#`, multi-line string `"""`.

### Attributes, macros and compiler directives
`@main` (on a type), `#if DEBUG`, `some Sequence<Element>`.

## Foundation

### Types and protocols
`URL`, `URLSession`, `URLResponse`, `HTTPURLResponse`, `Data`, `FileManager`, `FileHandle`, `Date`, `DateFormatter`, `Locale`, `TimeZone`, `UUID`, `JSONEncoder`, `JSONDecoder`, `LocalizedError`, `CharacterSet`, `String.CompareOptions`, `ObjCBool`, `Date.ISO8601FormatStyle`, `FileManager.DirectoryEnumerationOptions`.

### Initializers
`URL(fileURLWithPath:)`, `URL(fileURLWithPath:isDirectory:)`, `URL(string:)`, `Data(contentsOf:)`, `Data(_:)` from a UTF-8 view, `UUID()`, `Date()`, `Date(_:strategy:)` with `.iso8601`, `DateFormatter()`, `Locale(identifier:)`, `TimeZone(secondsFromGMT:)`, `JSONEncoder()`, `JSONDecoder()`, `String(data:encoding:)`.

### Methods
On `FileManager`: `fileExists(atPath:)`, `fileExists(atPath:isDirectory:)`, `createDirectory(at:withIntermediateDirectories:)`, `replaceItemAt(_:withItemAt:)`, `copyItem(at:to:)`, `removeItem(at:)`, `contentsOfDirectory(at:includingPropertiesForKeys:options:)`.
On `URL`: `deletingLastPathComponent()`, `appendingPathComponent(_:)`.
On `Data`: `write(to:)`.
On `FileHandle.standardError`: `write(_:)`.
On `URLSession`: `data(from:)` (async, throws).
On `JSONEncoder`: `encode(_:)`.
On `JSONDecoder`: `decode(_:from:)`.
On `DateFormatter`: `string(from:)`.
On `Date`: `formatted(_:)`.
On `String`: `components(separatedBy:)`, `replacingOccurrences(of:with:options:)`, `capitalized`.

### Properties
On `URL`: `path`, `lastPathComponent`, `pathExtension`, `scheme`.
On `FileManager`: `default`, `temporaryDirectory`.
On `FileHandle`: `standardError`.
On `URLSession`: `shared`.
On `HTTPURLResponse`: `statusCode`.
On `JSONEncoder`: `outputFormatting`.
On `DateFormatter`: `locale`, `timeZone`, `dateFormat`.
On `ObjCBool`: `boolValue`.
On `LocalizedError`: `errorDescription`.
On `UUID`: `uuidString`.

### Enum cases and static members
`String.Encoding.utf8` (`.utf8`), `JSONEncoder.OutputFormatting.prettyPrinted`, `.sortedKeys`, `FileManager.DirectoryEnumerationOptions.skipsHiddenFiles`, `CharacterSet.newlines` (`.newlines`), `String.CompareOptions.caseInsensitive`, `FormatStyle` members `.iso8601`, `.year()`, `.month()` (`Date.ISO8601FormatStyle`), parse strategy `.iso8601`, `FileManager.default`, `URLSession.shared`.

## ArgumentParser

### Types and protocols
`AsyncParsableCommand`, `CommandConfiguration`, `ExpressibleByArgument`, `NameSpecification` (through `.shortAndLong`, `.customLong(_:)`).

### Property wrappers
`@Argument(help:)`, `@Option(name:help:)`, `@Flag(name:help:)`, `@Flag(help:)`, `@Option(help:)`.

### Initializer
`CommandConfiguration(commandName:abstract:discussion:version:subcommands:)`, `CommandConfiguration(commandName:abstract:)`.

### Members
Requirement `static var configuration`, requirement `func run() async throws`, `NameSpecification.shortAndLong`, `NameSpecification.customLong(_:)`, the entry point generated by `@main` through `AsyncParsableCommand.main()`.

### Behaviour the transcript depends on (strings produced by the library, not by Gikh)
`Error: …` line for a thrown `LocalizedError` and exit code 1; generated `--help` text with `USAGE:`, `ARGUMENTS:`, `OPTIONS:`.
