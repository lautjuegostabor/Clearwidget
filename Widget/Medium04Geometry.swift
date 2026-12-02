import Foundation

// Source: 04 - Clear Medium.widgy (Lokki), SHA256
// 1510ed38534d5742bd040cd35ce08ba72e27b686149fadaf9c39b0e586da9e26.
// Widgy's normalized b/c/d/e are x/y/width/height.
// Pure geometry values avoid relying on platform-specific CGRect overlays.
enum Medium04Geometry {
    struct Box {
        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat
        var minX: CGFloat { x }
        var minY: CGFloat { y }
        var midX: CGFloat { x + width / 2 }
        var midY: CGFloat { y + height / 2 }
        var maxX: CGFloat { x + width }
        var maxY: CGFloat { y + height }
        func contains(_ other: Box) -> Bool {
            other.width >= 0 && other.height >= 0 && other.minX >= minX && other.minY >= minY && other.maxX <= maxX && other.maxY <= maxY
        }
    }
    static let canvas: CGFloat = 1600
    static let hello = Box(x: 103, y: 186, width: 316, height: 260)
    static let day = Box(x: 945, y: 204, width: 550, height: 132)
    static let month = Box(x: 945, y: 1264, width: 550, height: 132)
    static let weather = Box(x: 103, y: 1264, width: 550, height: 132)
    static let artwork = Box(x: 0, y: 140, width: 1600, height: 1300)
    static let indicatorWidth: CGFloat = 220
    static let hourY: CGFloat = 660
    static let minuteY: CGFloat = 786
    static let digitHeight: CGFloat = 160

    static func indicatorLeft(minute: Int) -> CGFloat {
        40 + 1300 * CGFloat(min(1439, max(0, minute))) / 1439
    }
    static func indicatorCenter(minute: Int) -> CGFloat {
        indicatorLeft(minute: minute) + indicatorWidth / 2
    }
    static func fillWidth(minute: Int) -> CGFloat {
        150 + 1300 * CGFloat(min(1439, max(0, minute))) / 1439
    }
}
