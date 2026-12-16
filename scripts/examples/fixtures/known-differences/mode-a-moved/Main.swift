// three lines added above the differing lines: the identities do not change


import Foundation

func load(_ name: String) -> String? {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "yi")
    try? FileManager.default.removeItem(at: URL(fileURLWithPath: name))
    return String(data: Data(), encoding: .utf8)
}

func twice() {
    formatter.locale = Locale(identifier: "yi")
    formatter.locale = Locale(identifier: "yi")
}
