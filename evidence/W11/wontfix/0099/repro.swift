// Task 0099: #selector of a Yiddish-named forwarding method of an Objective-C class.
import AppKit

typealias אַפּליקאַציע = NSApplication
extension NSApplication { func ענדיקן(_ sender: Any?) { terminate(sender) } }

let s = #selector(אַפּליקאַציע.ענדיקן(_:))
