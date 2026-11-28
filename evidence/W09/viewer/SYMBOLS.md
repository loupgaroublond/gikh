# Framework symbols used by the sources

Grouped by module. Labels are written as in the source. "(on X)" names the type a member is used on. Only `Sources/` counts: the harness (`Harness/main.swift`) is a test tool that is not converted; its extra symbols are listed at the end for completeness.

## Swift standard library

### Types and protocols
`String`, `String.Index`, `String.UnicodeScalarView`, `Character`, `Unicode.Scalar`, `Unicode.Scalar.Properties`, `Int`, `UInt32`, `Bool`, `Array`, `Set`, `Range`, `ClosedRange`, `Optional`, `Result` (the `fileImporter` completion's `Result<URL, any Error>`), `Error` (the implicit `error` in `catch`), `Sequence` (as `some Sequence<String>`), `Equatable`, `Hashable`, `Sendable`, `CaseIterable`, `Identifiable`, `RawRepresentable` (through `TokenKind: String`).

### Initializers
`Set(_:)`, `Array(_:)` (from `String.UnicodeScalarView` and from an `ArraySlice`), `String(repeating:count:)`.

### Methods and functions
On `Sequence`/`Array`/`Collection`: `map(_:)` (trailing closure), `filter(_:)` (trailing closure), `sorted(by:)` (trailing closure), `first(where:)` (trailing closure), `firstIndex(where:)`, `contains(_:)`, `contains(where:)` (trailing closure), `insert(_:at:)`, `remove(at:)`, `append(_:)`, `reversed()`, `+` (array concatenation).
On `String`: `split(whereSeparator:)`.
On `Optional`: `map(_:)` (with a function reference).
On `ClosedRange`: `contains(_:)` (with `"a"..."z"`, `"0"..."9"`).
Free functions: `min(_:_:)`.

### Properties
On `String`: `unicodeScalars`, `utf8`, `isEmpty`.
On `String.UnicodeScalarView`: `indices`, `endIndex`.
On `Unicode.Scalar`: `isASCII`, `value`, `properties`.
On `Unicode.Scalar.Properties`: `isDefaultIgnorableCodePoint`, `isBidiControl`, `isWhitespace`.
On `Character`: `isNewline` (as the key path `\.isNewline`).
On `Array`: `count`, `first`, `isEmpty`.
On `Identifiable`: `id` (implemented by `FileNode`, `Pane`; type `ID` used as `Pane.ID`).
On `RawRepresentable`: `rawValue` (harness only).

### Operators, literals and statements
`==`, `!=`, `<`, `>`, `>=`, `+`, `+=`, `-`, `-=`, `&&`, `||`, `!`, `??`, `?.`, `..<`, `...`, `as?`, key paths (`\.isNewline`, `\.children`, `\.layoutDirection`), unicode scalar escapes in string literals (`"\u{05F4}"`, `"\u{0B}"`), `if case .success(let folder) = result`, `switch` over enums with `case .text(let text)`, `guard`, `do`/`catch`, `throw`, `throws`, `mutating`, `private`, `private(set)`, `static`, `final`, `some`, `default:` argument (`subscript(_:default:)` in the harness only).

### Attributes and macros (Swift / concurrency)
`@main`, `@MainActor`.

## Foundation

### Types
`URL`, `URLResourceKey`, `URLResourceValues`, `FileManager`, `FileManager.DirectoryEnumerationOptions`, `Bundle`, `Data`, `UUID`, `CocoaError`, `CocoaError.Code`, `CharacterSet`, `ComparisonResult`, `String.Encoding`, `NSRange`, `FileWrapper`, `NSSize`, `CGFloat` (CoreGraphics, through Foundation/AppKit).

### Initializers
`UUID()`, `Data(_:)` (from `String.UTF8View`), `String(contentsOf:encoding:)`, `String(data:encoding:)`, `String(localized:)`, `NSRange(_:in:)` (from a `Range<String.Index>`), `FileWrapper(regularFileWithContents:)`, `CocoaError(_:)`, `NSSize(width:height:)`.

### Methods
On `FileManager`: `contentsOfDirectory(at:includingPropertiesForKeys:options:)`.
On `URL`: `deletingLastPathComponent()`, `resourceValues(forKeys:)`.
On `Bundle`: `url(forResource:withExtension:)`.
On `String`/`Substring` (`StringProtocol`): `trimmingCharacters(in:)`, `localizedStandardCompare(_:)`.

### Properties and static members
`FileManager.default`, `Bundle.main` (as `.main` default argument), `URL.lastPathComponent`, `URL.pathExtension`, `URLResourceValues.isDirectory`, `URLResourceKey.isDirectoryKey`, `FileManager.DirectoryEnumerationOptions.skipsHiddenFiles`, `String.Encoding.utf8`, `CharacterSet.whitespaces`, `ComparisonResult.orderedAscending`, `CocoaError.Code.fileReadCorruptFile`, `Error.localizedDescription`, `FileWrapper.regularFileContents`.

## SwiftUI

### Types and protocols
`App`, `Scene`, `View`, `DocumentGroup`, `FileDocument`, `FileDocumentConfiguration` (`file.document`, `file.fileURL`), `FileDocumentReadConfiguration` (as `ReadConfiguration`), `FileDocumentWriteConfiguration` (as `WriteConfiguration`), `NSViewRepresentable`, `NSViewRepresentableContext` (as `Context`), `NavigationSplitView`, `HSplitView`, `List`, `ForEach`, `Group`, `VStack`, `HStack`, `Spacer`, `Divider`, `Text`, `Label`, `Image`, `Button`, `ContentUnavailableView`, `ToolbarItemGroup`, `ToolbarItemPlacement`, `Rectangle`, `Color`, `LayoutDirection`, `EnvironmentValues`, `Edge.Set`, `Text.TruncationMode`, `State`, `Bindable`, `Binding` (through `$isChoosingFolder`, `$workspace.selectedFileURL`), `LabelStyle` (`.iconOnly`), `ButtonStyle` (`.borderless`).

### Protocol requirements implemented
`App.body`, `View.body`, `FileDocument.readableContentTypes`, `FileDocument.init(configuration:)`, `FileDocument.fileWrapper(configuration:)`, `NSViewRepresentable.makeNSView(context:)`, `NSViewRepresentable.updateNSView(_:context:)`, `NSViewRepresentable.makeCoordinator()`, `NSViewRepresentable.Coordinator` (associated type, satisfied by the nested class `Coordinator`).

### Initializers
`DocumentGroup(viewing:viewer:)` (written `DocumentGroup(viewing:) { file in … }`), `NavigationSplitView(sidebar:detail:)` (written `NavigationSplitView { … } detail: { … }`), `HSplitView(content:)`, `List(_:children:selection:rowContent:)`, `ForEach(_:content:)`, `Group(content:)`, `VStack(spacing:content:)`, `HStack(spacing:content:)`, `Spacer()`, `Divider()`, `Text(_:)` (with a `String` and with a literal), `Label(_:systemImage:)`, `Image(systemName:)`, `Button(_:systemImage:action:)` (with `action:` and with a trailing closure), `ContentUnavailableView(_:systemImage:description:)`, `ToolbarItemGroup(placement:content:)`, `Rectangle()`, `State(initialValue:)`.

### Modifiers and methods
`.navigationSplitViewColumnWidth(min:ideal:max:)`, `.toolbar(content:)`, `.help(_:)`, `.disabled(_:)`, `.fileImporter(isPresented:allowedContentTypes:onCompletion:)`, `.frame(minWidth:minHeight:)`, `.frame(minWidth:maxWidth:maxHeight:)`, `.navigationTitle(_:)`, `.environment(_:_:)`, `.onChange(of:_:)` (zero-parameter action closure), `.overlay(content:)`, `.strokeBorder(_:lineWidth:)` (on `Rectangle`), `.allowsHitTesting(_:)`, `.foregroundStyle(_:)`, `.lineLimit(_:)`, `.truncationMode(_:)`, `.labelStyle(_:)`, `.buttonStyle(_:)`, `.padding(_:_:)`, `.background(_:)`, `.contentShape(_:)`, `.onTapGesture(perform:)`, `Color.opacity(_:)`.

### Properties, enum cases and static members
`ToolbarItemPlacement.primaryAction`, `EnvironmentValues.layoutDirection`, `LayoutDirection.rightToLeft`, `Color.accentColor`, `Color.secondary`, `Color.clear`, `Text.TruncationMode.middle`, `Edge.Set.horizontal`, `Edge.Set.vertical`, `LabelStyle.iconOnly`, `ButtonStyle.borderless` (`PrimitiveButtonStyle.borderless`), `NSViewRepresentableContext.coordinator`, `.infinity` (`CGFloat.infinity`).

### Property wrappers and result builders
`@State` (with `_workspace` storage and `$isChoosingFolder` projection), `@Bindable` (with `$workspace.selectedFileURL`), `@ViewBuilder`.

### SF Symbol names (string literals, stay English)
`"folder.badge.plus"`, `"rectangle.split.2x1"`, `"folder"`, `"doc.text"`, `"xmark"`, `"exclamationmark.triangle"`.

## AppKit

### Types
`NSTextView`, `NSScrollView`, `NSTextStorage` (through `textView.textStorage`), `NSColor`, `NSFont`, `NSFont.Weight`, `NSMutableParagraphStyle`, `NSAttributedString`, `NSMutableAttributedString`, `NSAttributedString.Key`, `NSWritingDirection`, `NSTextAlignment`.

### Initializers and class methods
`NSTextView.scrollableTextView()`, `NSMutableParagraphStyle()`, `NSMutableAttributedString(string:attributes:)`, `NSFont.monospacedSystemFont(ofSize:weight:)`.

### Methods
On `NSTextStorage` (`NSMutableAttributedString`): `setAttributedString(_:)`. On `NSMutableAttributedString`: `addAttribute(_:value:range:)`.

### Properties
On `NSScrollView`: `hasVerticalScroller`, `autohidesScrollers`, `documentView`. On `NSTextView`: `isEditable`, `isSelectable`, `usesFindBar`, `isAutomaticLinkDetectionEnabled`, `baseWritingDirection`, `alignment`, `textContainerInset`, `backgroundColor`, `textStorage`. On `NSMutableParagraphStyle`: `baseWritingDirection`, `alignment`, `lineSpacing`.

### Enum cases and static members
`NSWritingDirection.rightToLeft`, `NSTextAlignment.right`, `NSFont.Weight.regular`, `NSFont.Weight.semibold`, `NSAttributedString.Key.font`, `.foregroundColor`, `.paragraphStyle`, `NSColor.textBackgroundColor`, `.labelColor`, `.secondaryLabelColor`, `.systemPink`, `.systemPurple`, `.systemTeal`, `.systemRed`, `.systemGreen`, `.systemOrange`, `.clear`.

No `#selector`, no `@objc`, no subclassing of AppKit classes.

## UniformTypeIdentifiers

`UTType`, `UTType(exportedAs:conformingTo:)`, `UTType.sourceCode`, `UTType.folder`.

## Observation

`@Observable` (macro; its expansion uses `Observable`, `ObservationRegistrar` and `@ObservationTracked`/`@ObservationIgnored` internally).

## Harness only (`Harness/main.swift`, not converted)

`CommandLine.arguments`, `exit(_:)`, `print(_:_:separator:)`, `String(contentsOfFile:encoding:)`, `String(format:_:)`, `URL(fileURLWithPath:)`, `FileManager.enumerator(at:includingPropertiesForKeys:)`, `FileManager.DirectoryEnumerator.allObjects`, `URL.path`, `zip(_:_:)`, `allSatisfy(_:)`, `joined(separator:)`, `Dictionary` with `subscript(_:default:)`, `TokenKind.allCases`, `rawValue`.
