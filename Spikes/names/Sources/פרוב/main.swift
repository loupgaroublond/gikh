import ״פרוב־מאדול
import ״יסוד

struct ״דאטן {
    let צאל: Int

    init(_ צאל: Int = 7) {
        self.צאל = צאל
    }
}

func ״לויף() {
    let דאטן = ״דאטן()
    let ב = ״דאטן()
    print(״באגריס("וועלט"))
    print("דאטן: \(דאטן.צאל), ב: \(ב.צאל)")
    let צייט = Date(timeIntervalSince1970: 0)
    print("צייט: \(צייט.timeIntervalSince1970)")
}

״לויף()
