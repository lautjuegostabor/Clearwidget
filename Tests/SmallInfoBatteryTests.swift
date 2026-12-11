import Foundation

@main struct SmallInfoBatteryTests {
    static func main() {
        assert(SmallInfoBatteryPolicy.level(-1) == nil)
        assert(SmallInfoBatteryPolicy.level(.nan) == nil)
        assert(SmallInfoBatteryPolicy.level(0.89) == 89)
        assert(SmallInfoBatteryPolicy.level(1) == 100)
        for n in 0...100 {
            assert(SmallInfoBatteryPolicy.state(level: n, plugged: true, lowPower: true) == .charging)
            assert(SmallInfoBatteryPolicy.state(level: n, plugged: false, lowPower: true) == .saving)
            assert(SmallInfoBatteryPolicy.state(level: n, plugged: false, lowPower: false) == (n <= 10 ? .critical : .normal))
        }
        assert(SmallInfoBatteryPolicy.state(level: nil, plugged: nil, lowPower: false) == .unknown)
        assert(SmallInfoBatteryPolicy.state(level: nil, plugged: true, lowPower: false) == .charging)
        print("305 state cases and 4 level cases passed")
    }
}
