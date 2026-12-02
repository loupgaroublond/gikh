import ArgumentParser
struct Tool: AsyncParsableCommand {
    static let configuration = CommandConfiguration()
    @Option var speed: Speed = .fast
    func run() async throws {}
}
enum Speed: String, ExpressibleByArgument {
    case fast, slow
    init?(argument: String) { self.init(rawValue: argument) }
}
