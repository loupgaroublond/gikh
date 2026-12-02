import ArgumentParser

struct Tool: ParsableCommand {
    @Option(name: .shortAndLong, help: "How many.") var top = 3
    @Option var plain = 4
    @Flag(help: "Loud.") var loud = false
    var explicit = Option(wrappedValue: 5, name: .shortAndLong, help: "Explicit.")
    func run() {}
}
