import ArgumentParser
struct Tool: AsyncParsableCommand {
    static let קאָנפֿיגוראַציע = CommandConfiguration()
    @Option var speed: Speed = .fast
    func run() async throws {}
}
enum Speed: String, ExpressibleByArgument {
    case fast, slow
    init?(אַרגומענט argument: String) { self.init(rawValue: argument) }
}
