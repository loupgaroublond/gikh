// Attempt (0229): no @objc forwarder; a generated static Selector constant, with the B→C step rewriting #selector(…) into
// a reference to it. COMPILES and is equal to Apple's selector: it is a new library declaration (not a rename) and a
// rewrite of the construct (see README).
import AppKit
typealias אַפּליקאַציע = NSApplication
extension NSApplication { static var ענדיקן־סעלעקטאָר: Selector { #selector(NSApplication.terminate(_:)) } }
print(NSStringFromSelector(אַפּליקאַציע.ענדיקן־סעלעקטאָר), אַפּליקאַציע.ענדיקן־סעלעקטאָר == #selector(NSApplication.terminate(_:)))
