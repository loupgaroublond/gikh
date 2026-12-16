// Mode C with planted differences (task 0184): lines 4 and 5 reach other declarations, and the Card conformance is gone.
struct ״לײענונג { let שטאָט: String, חודש: Int }
struct ״קאַרטל<״אינהאַלט: Equatable> { let אינהאַלט: ״אינהאַלט }
func באַשרײַבן(_ לײענונג: ״לײענונג) -> Int { לײענונג.חודש + לײענונג.שטאָט.utf8.count }
func מאַכן() -> ״קאַרטל<Int> { ״קאַרטל(אינהאַלט: ״לײענונג(שטאָט: "a", חודש: 2).חודש.hashValue) }
func איבערקערן(_ װערט: Int) -> Int { -װערט }
func האַלטן(_ װערט: Int) -> Int { װערט }
func ניצן() -> Int { האַלטן(באַשרײַבן(״לײענונג(שטאָט: "b", חודש: 3))) + מאַכן().אינהאַלט }
enum ״פּאָליצע { case אַלע, באַליבטע, לאַנג }
func קלײַבן() -> ״פּאָליצע { .באַליבטע }
