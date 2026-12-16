# Task 0213: the real plugin build (item 3)

A scratch SwiftPM package `zzgikh` depending on this workspace's package by path (`<workspace>` below), built with `swift build` (exit 0, no `warning:` line), and its English twin `zz-english` (the same two targets, every file English, no Gikh).

## Package.swift

```swift
// swift-tools-version: 6.4
import PackageDescription
let package = Package(
    name: "zz-gikh", platforms: [.macOS("27.0")],
    dependencies: [.package(name: "gikh", path: "<workspace>")],
    targets: [
        .target(
            name: "ZzLib", dependencies: [.product(name: "ביבליאָטעק", package: "gikh")],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]),
        .executableTarget(
            name: "zzapp", dependencies: ["ZzLib", .product(name: "ביבליאָטעק", package: "gikh")],
            plugins: [.plugin(name: "GikhPlugin", package: "gikh")]),
    ])
```

## Sources/ZzLib/Anchor.swift

```
// So that SwiftPM takes ZzLib for a Swift target: its only other source is ZzLib.gikh.
```

## Sources/ZzLib/ZzLib.gikh

```
‏⁧פֿאַרלענגערונג ״רײע {⁩
‏    ⁧עפֿנטלעך פֿונקציע ⁦drop⁩(בשעת פּראָבע: (״עלעמענט) -> ״בול) -> [״שטריקל] { [⁨"the program's own drop"⁩] }⁩
‏⁧}⁩
‏⁧עפֿנטלעך פֿונקציע ⁦zz־װײַזן⁩(_ איקס: ״אַבי) { דרוקן(איקס) }⁩
‏⁧עפֿנטלעך סטרוקטור ⁦Bag⁩ {⁩
‏    ⁧עפֿנטלעך שאַפֿן() {}⁩
‏    ⁧עפֿנטלעך פֿונקציע ⁦zzq⁩(פֿאַר ⁦n⁩: ״גאַנץ) -> ״שטריקל { ⁨"Bag.zzq /(⁦n⁩)"⁩ }⁩
‏⁧}⁩
```

## Sources/zzapp/Glue.swift

```
import ZzLib
```

## Sources/zzapp/main.gikh

```
‏⁧לאָז ⁦xs⁩ = [3, 1, 2]⁩
‏⁧דרוקן(⁦xs⁩.⁦drop⁩(בשעת: { $0 > 2 }))⁩
```

The `.gikh` files are `gikh to-yiddish` of the English twin's `ZzLib.swift` and `main.swift`; `Glue.swift` (`import ZzLib`) is the same file in both packages. `Anchor.swift` is a comment only: SwiftPM refuses a library target whose only source is a `.gikh` file ("public headers directory path … is invalid").

## The facts files the plugin wrote (.build/plugins/outputs/zzgikh/<target>/destination/GikhPlugin/.GikhTargetFacts.txt)

ZzLib:

```
gikh-target-facts 1
declared	Bag
declared	drop
declared	zzq
declared	zz־װײַזן
own-member	func	drop(בשעת:)
own-member	func	zzq(פֿאַר:)
own-member	init	()
```

zzapp:

```
gikh-target-facts 1
declared	xs
unknown-import	ZzLib
```

## Generated main.swift of zzapp (after the #sourceLocation line)

```swift
let xs = [3, 1, 2]
print(xs.drop(בשעת: { $0 > 2 }))
```

## Output

- English twin (`swift build`, run `zzapp`): `["the program\'s own drop"]`
- Gikh package (`swift build`, run `zzapp`): `["the program\'s own drop"]`

Same output: the rule stood back for the target (`unknown-import ZzLib`, from `Glue.swift`), the call kept `בשעת` and reached ZzLib's own `drop(בשעת:)`.

## The same package against the base tool (`toxtsomn`)

A copy of this workspace's sources with the five changed files (`GikhPlugin.swift`,
`ModeCTargetFacts.swift`, `BuildCommands.swift`, `TranspileCommands.swift`, `main.swift`) restored
from `toxtsomn` (`jj file show -r toxtsomn`), the same `zzgikh` package pointed at that copy,
`swift build` exit 0:

- facts of zzapp: `gikh-target-facts 1` / `declared xs` (no `unknown-import`: the plugin gave
  `target-facts` the `.gikh` file only);
- generated `main.swift`: `print(xs.drop(while: { $0 > 2 }))`;
- run: `[1, 2]`: **silently not** what the English program prints. This is review finding R1,
  through the real plugin, and this change removes it.
