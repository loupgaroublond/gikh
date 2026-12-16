// A typealias of the function type is not escaping: the Yiddish word says nothing about escaping.
typealias אַנטלױפֿנדיקער = () -> Void
final class H {
    var saved: (() -> Void)?
    func f(_ g: אַנטלױפֿנדיקער) { saved = g }
}
