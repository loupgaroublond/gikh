// Mode C of a made-up app (task 0184): own names declared in a `let` list and a generic parameter.
struct ״לײענונג { let שטאָט: String, חודש: Int }
struct ״קאַרטל<״אינהאַלט: Equatable>: Equatable { let אינהאַלט: ״אינהאַלט }
func באַשרײַבן(_ לײענונג: ״לײענונג) -> Int { לײענונג.חודש + לײענונג.שטאָט.count }
func מאַכן() -> ״קאַרטל<Int> { ״קאַרטל(אינהאַלט: ״לײענונג(שטאָט: "a", חודש: 2).חודש) }
func איבערקערן(_ װערט: Int) -> Int { -װערט }
func האַלטן(_ װערט: Int) -> Int { װערט }
func ניצן() -> Int { האַלטן(באַשרײַבן(״לײענונג(שטאָט: "b", חודש: 3))) + מאַכן().אינהאַלט }
enum ״פּאָליצע { case אַלע, באַליבטע, לאַנג }
func קלײַבן() -> ״פּאָליצע { .באַליבטע }
