import AppKit
typealias אַפּליקאַציע = NSApplication
extension NSApplication { @objc func ענדיקן(_ sender: Any?) { terminate(sender) } }
print(NSStringFromSelector(#selector(אַפּליקאַציע.ענדיקן(_:))), NSStringFromSelector(#selector(NSApplication.terminate(_:))))
