# W09a.1 Checklist: API area to source location

| API area | Where it is exercised |
|---|---|
| Foundation | Sources/FileLoader.swift:5 (`FileManager`), Sources/FileLoader.swift:19 (`Data`, `URL`), Sources/Commands.swift:144 (`DateFormatter`, `Locale`, `TimeZone`), Sources/Commands.swift:167 (`Date` with `.iso8601`), Sources/Commands.swift:29 (`JSONEncoder`), Sources/Commands.swift:185 (`JSONDecoder`), Sources/Errors.swift:4 (`LocalizedError`) |
| ArgumentParser | Sources/TextTool.swift:3 (`@main`, `AsyncParsableCommand`, `CommandConfiguration` with subcommands), Sources/Commands.swift:10, :13, :16 (`@Argument`, `@Option`, `@Flag`), Sources/StringProcessing.swift:5 (`ExpressibleByArgument`) |
| File I/O | Sources/FileLoader.swift:11 (read), Sources/FileLoader.swift:27 (write through a temporary file with `defer`), Sources/FileLoader.swift:44 (list a folder) |
| Networking | Sources/PageFetcher.swift:23 (`URLSession` async `data(from:)`), Sources/PageFetcher.swift:24 (`HTTPURLResponse` status check), Sources/Commands.swift:105 (the fetch command) |
| String processing | Sources/StringProcessing.swift:23 (`sentenceCased`), Sources/StringProcessing.swift:73 (dynamic `Regex`), Sources/PageFetcher.swift:54 (`#/…/#` literals), Sources/PageFetcher.swift:44 (`try Regex(…)`), Sources/TextStatistics.swift:56 (`split` into `Substring`s), Sources/Commands.swift:36 (multi-line string), Sources/Commands.swift:63 (raw string) |

Other language features requested: `willSet`/`didSet` at Sources/TextStatistics.swift:86 and :92; `#if DEBUG` at Sources/FileLoader.swift:16; key path `\.count` at Sources/TextStatistics.swift:44; generics at Sources/TextStatistics.swift:69; protocol at Sources/TextStatistics.swift:24; `switch` at Sources/StringProcessing.swift:12; `guard` at Sources/FileLoader.swift:13; `async`/`await` at Sources/PageFetcher.swift:23.
