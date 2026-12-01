import Foundation

func wave(_ day: Int) -> Double {
    let phase = Double(day) / 365.0
    return sin(phase) + sin(Double(day * 7))
}
