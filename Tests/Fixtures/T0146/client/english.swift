// Task 0146: the English calls. Its output is what client/yiddish.swift must print.
import Kit

func show<S: Shape>(_ shape: S) { print(S.self, shape.describe()) }
show(1.mark(5))
show(1.tag(5, twice: true))
show(1.tag(5))
show(1.plain(5))
show(1.exported(5))
print(1.count())
