# W09a.1 Checklist: API area to source location

| API area | Where it is exercised |
|---|---|
| Foundation | FileLoader.gikh:5 (`FileManager`), FileLoader.gikh:12,16 (`Data`, `URL`), Commands.gikh:144-146 (`DateFormatter`, `Locale`, `TimeZone`), Commands.gikh:167 (`Date` with `.iso8601`), Commands.gikh:29 (`JSONEncoder`), Commands.gikh:185 (`JSONDecoder`), Errors.gikh:14 (`LocalizedError`) |
| ArgumentParser | TextTool.gikh:3,5 (`@main`, `AsyncParsableCommand`, `CommandConfiguration` with subcommands), Commands.gikh:10, :13, :16 (`@Argument`, `@Option`, `@Flag`), StringProcessing.gikh:5 (`ExpressibleByArgument`) |
| File I/O | FileLoader.gikh:11 (read), FileLoader.gikh:24,30 (write through a temporary file with `defer`), FileLoader.gikh:41 (list a folder) |
| Networking | PageFetcher.gikh:14,23 (`URLSession` async `data(from:)`), PageFetcher.gikh:24 (`HTTPURLResponse` status check), Commands.gikh:105 (the fetch command) |
| String processing | StringProcessing.gikh:23 (`sentenceCased`), StringProcessing.gikh:73 (dynamic `Regex`), PageFetcher.gikh:54 (`#/…/#` literals), PageFetcher.gikh:44 (`try Regex(…)`), TextStatistics.gikh:55-56 (`split` into `Substring`s), Commands.gikh:36 (multi-line string), Commands.gikh:63 (raw string) |

Other language features requested: `willSet`/`didSet` at TextStatistics.gikh:86 and :92; `#if DEBUG` was at FileLoader.gikh:16 and was removed before conversion (task 0078, QUESTIONS G3); key path `\.count` at TextStatistics.gikh:44; generics at TextStatistics.gikh:69; protocol at TextStatistics.gikh:24; `switch` at StringProcessing.gikh:12; `guard` at FileLoader.gikh:13; `async`/`await` at PageFetcher.gikh:23.
