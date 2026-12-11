import Foundation

enum SmallInfoBatteryState: String {
    case normal, charging, saving, critical, unknown
}

enum SmallInfoBatteryPolicy {
    static func level(_ raw: Float) -> Int? {
        guard raw.isFinite, (0...1).contains(raw) else { return nil }
        return Int((raw * 100).rounded())
    }
    static func state(level: Int?, plugged: Bool?, lowPower: Bool) -> SmallInfoBatteryState {
        if plugged == true { return .charging }
        if lowPower { return .saving }
        if let level, level <= 10 { return .critical }
        if plugged == false { return .normal }
        return .unknown
    }
}
