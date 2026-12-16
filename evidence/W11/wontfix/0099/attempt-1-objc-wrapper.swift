// Compiles. The selector it makes is "ענדיקן:", not "terminate:" (run-objc-wrapper).
import AppKit
typealias אַפּליקאַציע = NSApplication
extension NSApplication { @objc func ענדיקן(_ sender: Any?) { terminate(sender) } }
func f() -> Selector { #selector(אַפּליקאַציע.ענדיקן(_:)) }
