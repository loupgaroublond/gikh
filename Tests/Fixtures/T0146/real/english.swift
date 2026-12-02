// Task 0146: SwiftUI's two client-emitted modifiers with a conditional opaque result, called in English.
import SwiftUI

@MainActor func tagged() -> some View { Text("a").tag(1, includeOptional: true) }
@MainActor func tasked() -> some View { Text("a").task { } }
@MainActor func both() -> some View { Text("a").tag("b").task(priority: .background) { } }
print(type(of: tagged()))
print(type(of: tasked()))
print(type(of: both()))
