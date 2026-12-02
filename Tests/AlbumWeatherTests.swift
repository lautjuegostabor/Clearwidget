import Foundation
@main
struct AlbumWeatherTests {
    static func main() {
        let cases: [(String,String)] = [
            ("Rain", "heavy-rain"), ("Lluvia", "heavy-rain"),
            ("Sun Showers","rain-cloud"), ("Lluvia con sol","rain-cloud"),
            ("Heavy Rain","rainfall"), ("Lluvia intensa","rainfall"),
            ("Isolated Thunderstorms","wet"), ("Tormentas aisladas","wet"),
            ("Scattered Thunderstorms","wet"), ("Tormentas dispersas","wet"),
            ("Strong Storms","rainfall"), ("Tormenta fuerte","rainfall"),
            ("Hail","blowing-snow"), ("Granizo","blowing-snow"),
            ("Hurricane","duststorm"), ("Huracán","duststorm"),
            ("Tropical Storm","duststorm"), ("Blowing Snow","blowing-snow"),
            ("Snow","snow-storm"), ("Freezing Drizzle","moderate-rain"),
            ("Clear","sun"), ("Cloudy","clouds"), ("Fog","fog"),
            ("Thunderstorms","cloud-lightning"), ("Windy","windy-weather")
        ]
        for (state,expected) in cases {
            precondition(AlbumWeatherGlyph.asset(condition: state, code: 95, day: true) == expected, state)
        }
        precondition(AlbumWeatherGlyph.asset(condition: "Clear", code: 0, day: false) == "moon-and-stars")
        precondition(AlbumWeatherGlyph.asset(condition: nil, code: 65, day: true) == "rainfall")
        precondition(AlbumWeatherGlyph.asset(condition: nil, code: nil, day: true) == nil)
        print("Album weather mappings passed")
    }
}
