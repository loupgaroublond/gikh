import ״פרוב־מאדול
import ״יסוד

struct ״דאטן {
    let צאל: Int

    init(_ צאל: Int = 7) {
        self.צאל = צאל
    }
}

// A declared name with a leading ״ and an internal ־ (W01.3), and a plain one with ־.
func ״הויפט־לויף() {
    let דאטן = ״דאטן()
    let ב = ״דאטן()
    print(״באגריס("וועלט"))
    print("דאטן: \(דאטן.צאל), ב: \(ב.צאל)")
    let צייט = Date(timeIntervalSince1970: 0)
    print("צייט: \(צייט.timeIntervalSince1970)")
}

let לויף־פונקציע = ״הויפט־לויף
לויף־פונקציע()
