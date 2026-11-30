import SwiftUI
import AppKit

enum Probe {
    static let env = ProcessInfo.processInfo.environment
    static let mode = env["RTL_MODE"] ?? ""
    static func log(_ s: String) {
        let line = "PROBE " + s + "\n"
        if let path = env["PROBE_LOG"], let h = FileHandle(forWritingAtPath: path) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); try? h.close() }
    }
    static func dir(_ d: NSUserInterfaceLayoutDirection?) -> String { d == nil ? "nil" : (d == .rightToLeft ? "RTL" : "LTR") }
}

struct ProbeRTL: ViewModifier {
    func body(content: Content) -> some View {
        if Probe.mode.contains("env") { content.environment(\.layoutDirection, .rightToLeft) } else { content }
    }
}

struct ProbeReport: View {
    @Environment(\.layoutDirection) private var direction
    var body: some View {
        Color.clear.frame(width: 0, height: 0).onAppear {
            Probe.log("swiftui root layoutDirection=\(direction == .rightToLeft ? "RTL" : "LTR")")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                Probe.log("NSApp.userInterfaceLayoutDirection=\(Probe.dir(NSApp.userInterfaceLayoutDirection))")
                for w in NSApp.windows { Probe.log("window \(w.title) contentView=\(Probe.dir(w.contentView?.userInterfaceLayoutDirection)) frameSuper=\(Probe.dir(w.contentView?.superview?.userInterfaceLayoutDirection))") }
                Probe.log("preferredLocalizations=\(Bundle.main.preferredLocalizations) localizations=\(Bundle.main.localizations) dev=\(Bundle.main.developmentLocalization ?? "nil")")
                Probe.log("Locale.preferredLanguages=\(Locale.preferredLanguages)")
                Probe.log("AppleTextDirection=\(String(describing: UserDefaults.standard.object(forKey: "AppleTextDirection"))) NSForceRTL=\(String(describing: UserDefaults.standard.object(forKey: "NSForceRightToLeftWritingDirection")))")
                Probe.log("AppKit bundle prefLoc=\(Bundle(for: NSApplication.self).preferredLocalizations)")
            }
        }
    }
}

@main
struct RecipeBookApp: App {
    @State private var store = RecipeStore()

    init() {
        Probe.log("mode=\(Probe.mode)")
        Probe.log("in App.init NSApp is \(NSApp == nil ? "nil" : "set, dir=\(Probe.dir(NSApp.userInterfaceLayoutDirection))")")
        if Probe.mode.contains("register") {
            UserDefaults.standard.register(defaults: ["AppleTextDirection": true, "NSForceRightToLeftWritingDirection": true])
            Probe.log("registered")
        }
        if Probe.mode.contains("setpersist") {
            UserDefaults.standard.set(true, forKey: "AppleTextDirection")
            Probe.log("set persistent")
        }
        if Probe.mode.contains("volatile") {
            UserDefaults.standard.setVolatileDomain(["AppleTextDirection": true], forName: UserDefaults.argumentDomain)
            Probe.log("set volatile")
        }
        if Probe.mode.contains("regtext") {
            UserDefaults.standard.register(defaults: ["AppleTextDirection": true])
        }
        if Probe.mode.contains("regforce") {
            UserDefaults.standard.register(defaults: ["NSForceRightToLeftWritingDirection": true])
        }
    }

    var body: some Scene {
        WindowGroup("רעצעפּטן־בוך") {
            ContentView()
                .environment(store)
                .frame(minWidth: 820, minHeight: 520)
                .background(ProbeReport())
                .modifier(ProbeRTL())
        }
    }
}
