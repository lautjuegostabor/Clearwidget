import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import CoreText

enum InfoFinish {
    case color, liquid, crystal
    var defaultOuter: Double { self == .color ? 0.85 : self == .liquid ? 0.45 : 0.15 }
    var defaultInner: Double { self == .color ? 0.95 : self == .liquid ? 0.55 : 0.25 }
}
struct SmallInfoConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Small · Hello"
    @Parameter(title: "Hola en japonés", default: false) var japanese: Bool
    @Parameter(title: "Opacidad exterior (automática si vacía)") var outer: AlbumOpacity?
    @Parameter(title: "Opacidad interior (automática si vacía)") var inner: AlbumOpacity?
    @Parameter(title: "Acción Hello") var home: SystemShortcut?
    @Parameter(title: "Abrir Reloj") var clock: SystemShortcut?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir Batería") var battery: SystemShortcut?
    @Parameter(title: "Abrir Clima") var weather: SystemShortcut?
    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$japanese
            \.$outer
            \.$inner
            \.$home
            \.$clock
            \.$calendar
            \.$battery
            \.$weather
        }
    }
}
private struct InfoBattery {
    let level: Int?
    let state: SmallInfoBatteryState
    static let unavailable = InfoBattery(level: nil, state: .unknown)
    @MainActor static func read() -> InfoBattery {
        let d = UIDevice.current
        let previous = d.isBatteryMonitoringEnabled
        d.isBatteryMonitoringEnabled = true
        defer { d.isBatteryMonitoringEnabled = previous }
        let level = SmallInfoBatteryPolicy.level(d.batteryLevel)
        let plugged: Bool?
        switch d.batteryState {
        case .charging, .full: plugged = true
        case .unplugged: plugged = false
        default: plugged = nil
        }
        let state = SmallInfoBatteryPolicy.state(level: level, plugged: plugged,
                                               lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
        return InfoBattery(level: level, state: state)
    }
    var asset: String? {
        switch state {
        case .charging: return "SmallInfoRecharge"
        case .saving: return "SmallInfoBatterySaving"
        case .critical: return "SmallInfoBatteryCritical"
        case .normal: return "SmallInfoBattery"
        case .unknown: return nil
        }
    }
    var text: String {
        guard let level else { return "Batería no disponible" }
        return "Tenés un \(level)% restante de batería"
    }
}
private struct SmallInfoEntry: TimelineEntry {
    let date: Date
    let reading: WeatherReading
    let battery: InfoBattery
    let configuration: SmallInfoConfiguration
}
private struct SmallInfoProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> SmallInfoEntry {
        SmallInfoEntry(date: .now, reading: .empty, battery: .unavailable, configuration: SmallInfoConfiguration())
    }
    func snapshot(for configuration: SmallInfoConfiguration, in context: Context) async -> SmallInfoEntry {
        let now = Date()
        let battery: InfoBattery = context.isPreview ? .unavailable : await InfoBattery.read()
        return SmallInfoEntry(date: now, reading: ForecastDisk.cached(at: now)?.reading(at: now) ?? .empty,
                              battery: battery, configuration: configuration)
    }
    func timeline(for configuration: SmallInfoConfiguration, in context: Context) async -> Timeline<SmallInfoEntry> {
        if !context.isPreview && WidgetInteraction.current(at: .now) == nil {
            await WeatherService.shared.refreshIfDue(at: .now)
        }
        let now = Date()
        let cache = ForecastDisk.cached(at: now)
        let battery: InfoBattery = context.isPreview ? .unavailable : await InfoBattery.read()
        // Battery sample is not fabricated for future entries. WidgetKit may defer refresh.
        let deadline = min(now.addingTimeInterval(900), ForecastDisk.nextRefresh(at: now, cache: cache))
        var dates = [now]
        var minute = Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970/60)+1)*60)
        while minute < deadline && dates.count < 16 {
            dates.append(minute); minute = minute.addingTimeInterval(60)
        }
        return Timeline(entries: dates.map {
            SmallInfoEntry(date: $0, reading: cache?.reading(at: $0) ?? .empty, battery: battery, configuration: configuration)
        }, policy: .after(max(now.addingTimeInterval(60), deadline)))
    }
}
private enum InfoTypography {
    static let fontAvailable: Bool = {
        guard let url = Bundle.main.url(forResource: "VolteRounded-Bold", withExtension: "ttf") else { return false }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return UIFont(name: "VolteRounded-Bold", size: 12) != nil
    }()
    static func font(_ size: CGFloat) -> Font {
        fontAvailable ? .custom("VolteRounded-Bold", size: size) : .system(size: size, weight: .bold, design: .rounded)
    }
}
private struct SmallInfoView: View {
    let entry: SmallInfoEntry
    let finish: InfoFinish
    private let locale = Locale(identifier: "es_AR")
    private let outerColor = Color(red: 57/255, green: 64/255, blue: 80/255)
    private let innerColor = Color(red: 70/255, green: 77/255, blue: 95/255)
    private let japaneseColor = Color(red: 209/255, green: 219/255, blue: 192/255)
    private var config: SmallInfoConfiguration { entry.configuration }
    private var outer: Double { config.outer?.fraction ?? finish.defaultOuter }
    private var inner: Double { config.inner?.fraction ?? finish.defaultInner }
    private func date(_ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = locale; f.calendar = .autoupdatingCurrent; f.timeZone = .autoupdatingCurrent
        f.dateFormat = pattern
        return f.string(from: entry.date)
    }
    private var weatherText: String {
        guard entry.reading.current != nil else { return "Clima no disponible" }
        return "\(GlassCondition.description(entry.reading.code)), con \(WeatherReading.degrees(entry.reading.current))C"
    }
    @ViewBuilder private func image(_ name: String) -> some View {
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let img = UIImage(contentsOfFile: url.path) {
            Image(uiImage: img).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit()
        } else {
            // No imitation or wrong Plumpy asset; missing resources are caught by the release preflight.
            Color.clear
        }
    }
    @ViewBuilder private func tap<V: View>(_ shortcut: SystemShortcut?, label: String, @ViewBuilder content: () -> V) -> some View {
        Group {
            if let shortcut {
                Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                    content().contentShape(.interaction, Rectangle())
                }
            } else {
                Button(intent: StayOnGlassSmall()) {
                    content().contentShape(.interaction, Rectangle())
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHint(shortcut == nil ? "Elegí la acción en Editar widget" : "Abrir aplicación configurada")
    }
    private func row(_ asset: String?, _ value: String, _ s: CGFloat) -> some View {
        HStack(spacing: 7*s) {
            Group {
                if let asset { image(asset) }
                else { Color.clear }
            }
            .frame(width: 17*s, height: 17*s)
            .accessibilityHidden(true)
            Text(value)
                .font(InfoTypography.font(12*s))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 32*s, alignment: .center)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)/220
            ZStack {
                if finish == .crystal {
                    WidgetSurfaceLayer(surface: .crystal, alpha: outer)
                }
                ContainerRelativeShape().fill(outerColor.opacity(outer))
                VStack(spacing: 5*s) {
                    tap(config.home, label: "Hello") {
                        HStack(spacing: 4*s) {
                            image("Medium04-Info")
                                .frame(width: 55*s, height: 18*s)
                            if config.japanese {
                                Text("- こんにちは")
                                    .font(.system(size: 13*s, weight: .semibold, design: .rounded))
                                    .foregroundStyle(japaneseColor)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(height: 24*s)
                        .padding(.horizontal, 11*s)
                    }
                    VStack(spacing: 2*s) {
                        tap(config.clock, label: "Abrir Reloj") {
                            Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(locale))
                                .font(InfoTypography.font(39*s))
                                .monospacedDigit()
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .frame(height: 47*s)
                        }
                        tap(config.calendar, label: "Abrir Calendario") {
                            row("SmallInfoCalendar", "Hoy es " + date("EEEE d 'de' MMMM"), s)
                        }
                        tap(config.battery, label: "Abrir Batería") {
                            row(entry.battery.asset, entry.battery.text, s)
                        }
                        tap(config.weather, label: "Abrir Clima") {
                            let glyph = AlbumWeatherGlyph.asset(condition: entry.reading.appleCondition,
                                                               code: entry.reading.code, day: entry.reading.isDay)
                            row(glyph.map { "AlbumWeather-" + $0 }, weatherText, s)
                        }
                    }
                    .padding(.horizontal, 12*s)
                    .frame(maxHeight: .infinity, alignment: .center)
                    .background {
                        RoundedRectangle(cornerRadius: 29*s, style: .continuous)
                            .fill(innerColor.opacity(inner))
                            .allowsHitTesting(false)
                    }
                }
                .padding(10*s)
            }
            .foregroundStyle(.white)
            .clipShape(ContainerRelativeShape())
            .frame(width: g.size.width, height: g.size.height)
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}
private struct SmallInfoColorWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetSmallInfoColor", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .color)
        }
        .configurationDisplayName("Hello · Colorida")
        .description("Hora, fecha, batería y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct SmallInfoGlassWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetSmallInfoGlass", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .liquid)
        }
        .configurationDisplayName("Hello · Liquid Glass")
        .description("Hora, fecha, batería y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

private struct SmallInfoCrystalWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetSmallInfoCrystal", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .crystal)
        }
        .configurationDisplayName("Hello · Crystal")
        .description("Hora, fecha, batería y clima; saludo configurable.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

struct SmallInfoBundle: WidgetBundle {
    var body: some Widget {
        SmallInfoColorWidget()
        SmallInfoGlassWidget()
        SmallInfoCrystalWidget()
    }
}
