// Task 0146: the same calls as client/english.swift through the generated wrappers, and nothing else: one direct
// English reference to an original in this module would make the compiler emit its descriptor here and hide the bug.
import _קיט

func show<S: ״פארעם>(_ shape: S) { print(S.self, shape.describe()) }
show(1.צייכן(5))
show(1.עטיקעט(5, צווייפל: true))
show(1.עטיקעט(5))
show(1.פשוט(5))
show(1.ארויסגעפירט(5))
print(1.צאל())
