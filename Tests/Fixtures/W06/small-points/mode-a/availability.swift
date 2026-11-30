@available(macOS 27, iOS 26, watchOS 26, visionOS 26, tvOS 26, macCatalyst 26, *)
func show() {}

@available(macOS, introduced: 27, deprecated: 28, message: "old")
@available(iOSApplicationExtension, unavailable)
@available(swift 6)
func showOld() {}

@backDeployed(before: macOS 27, iOS 26)
public func shown() -> Int { 1 }

func check() {
    if #available(macOS 27, iOS 26, *) {
        show()
    }
    if #unavailable(watchOS 26) {
        showOld()
    }
    guard #available(visionOS 26, *) else { return }
}

let macOS = 1
let iOS = macOS
