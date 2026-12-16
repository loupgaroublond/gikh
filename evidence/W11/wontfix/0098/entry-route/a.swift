import Foundation
struct A {
    static func main() async {
        print("on the main thread:", pthread_main_np() != 0)
    }
}
