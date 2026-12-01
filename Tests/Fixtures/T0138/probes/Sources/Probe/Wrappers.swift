import ArgumentParser

struct Count: AsyncParsableCommand {
    @Argument(help: "files")
    var files: [String]

    @Option(name: .shortAndLong, help: "top")
    var top = 3

    @Flag(name: .customLong("json"), help: "json")
    var json = false

    @Flag(help: "write")
    var write = false

    @Option(help: "length")
    var length = 120

    @Option(help: "date")
    var date: String?

    @Argument(help: "address")
    var address: String

    func run() async throws {}
}
