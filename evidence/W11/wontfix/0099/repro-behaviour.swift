// Task 0099, behaviour proof: the Yiddish route COMPILES once the forwarder is @objc, and means another selector.
// No window is opened and nothing is terminated: only selectors and a menu item are built and compared.
import AppKit

typealias אַפּליקאַציע = NSApplication
extension NSApplication { @objc func ענדיקן(_ sender: Any?) { terminate(sender) } }   // what the library would write

let yiddish = #selector(אַפּליקאַציע.ענדיקן(_:))
let apple = #selector(NSApplication.terminate(_:))
print("Yiddish selector:", NSStringFromSelector(yiddish), "| Apple's:", NSStringFromSelector(apple))
print("selectors equal:", yiddish == apple)
if yiddish != apple { print("DIFFERENT: #selector(אַפּליקאַציע.ענדיקן(_:)) is `\(NSStringFromSelector(yiddish))`, #selector(NSApplication.terminate(_:)) is `\(NSStringFromSelector(apple))`") }

// What Cocoa and callers do with an action: look it up by name.
let item = NSMenuItem(title: "Quit", action: yiddish, keyEquivalent: "q")
let byName = NSSelectorFromString("terminate:")
print("item.action == NSSelectorFromString(\"terminate:\"):", item.action == byName)
print("item.action name:", item.action.map(NSStringFromSelector) ?? "nil")
if item.action != byName { print("DIFFERENT: a menu item built with the Yiddish selector is not the item for `terminate:`: a lookup of its action by Apple's name (NSSelectorFromString(\"terminate:\")) misses it") }
print("NSApplication responds to both:", NSApplication.instancesRespond(to: yiddish), NSApplication.instancesRespond(to: byName))
