// The only Yiddish-compatible entry point without the attribute is a main.swift that calls the type (entry-route/):
// that is a different program structure, not a rename. Reference: the attributed form.
import Foundation
@main struct A {
    static func main() async {
        print("on the main thread:", pthread_main_np() != 0)
    }
}
