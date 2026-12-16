import Foundation
// What ביבליאָטעק's task 0227 emits for #Predicate (S1 of docs/w11-plan.md): a Yiddish declaration of Apple's macro.
@freestanding(expression) public macro ״פּרעדיקאַט<each Input>(_ body: (repeat each Input) -> Bool) -> Foundation.Predicate<repeat each Input> = #externalMacro(module: "FoundationMacros", type: "PredicateMacro")
