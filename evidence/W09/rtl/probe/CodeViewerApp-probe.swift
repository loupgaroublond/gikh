import SwiftUI

enum Probe {
    static let env = ProcessInfo.processInfo.environment
    static let mode = env["RTL_MODE"] ?? ""
    static func log(_ s: String) {
        if let path = env["PROBE_LOG"], let h = FileHandle(forWritingAtPath: path) { h.seekToEndOfFile(); h.write(("PROBE " + s + "\n").data(using: .utf8)!); try? h.close() }
    }
}

struct ProbeRTL: ViewModifier {
    func body(content: Content) -> some View {
        if Probe.mode.contains("env") { content.environment(\.layoutDirection, .rightToLeft) } else { content }
    }
}

@main
struct CodeViewerApp: App {
    init() {
        if Probe.mode.contains("setpersist") { UserDefaults.standard.set(true, forKey: "AppleTextDirection") }
        Probe.log("mode=\(Probe.mode) prefLoc=\(Bundle.main.preferredLocalizations)")
    }
    var body: some Scene {
        DocumentGroup(viewing: SourceDocument.self) { file in
            DocumentWindow(text: file.document.text, fileURL: file.fileURL)
                .modifier(ProbeRTL())
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { Probe.log("NSApp dir=\(NSApp.userInterfaceLayoutDirection == .rightToLeft ? "RTL" : "LTR")") } }
        }
    }
}
