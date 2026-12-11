import SwiftUI
import WidgetKit
import AppIntents
import UIKit
import CoreText

enum InfoFinish: String, AppEnum {
    case color, pastel, liquid, crystal, blur
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Acabado Hello"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .color: "Colorida original", .pastel: "Colorida nueva",
        .liquid: "Liquid Glass", .crystal: "Crystal", .blur: "Blur"
    ]
    var defaultOuter: Double {
        switch self { case .color: return 0.85; case .pastel: return 1; case .liquid: return 0.45; case .crystal: return 0.15; case .blur: return 0.35 }
    }
    var defaultInner: Double {
        switch self { case .color: return 0.95; case .pastel: return 1; case .liquid: return 0.55; case .crystal: return 0.25; case .blur: return 0.45 }
    }
}
struct SmallInfoConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Small · Hello"
    @Parameter(title: "Mostrar Hello", default: true) var showHello: Bool
    @Parameter(title: "Hola en japonés", default: false) var japanese: Bool
    @Parameter(title: "Clima en colores pastel", default: false) var pastelWeather: Bool
    @Parameter(title: "Acabado (solo Unificada)", default: .color) var style: InfoFinish
    @Parameter(title: "Opacidad exterior (automática si vacía)") var outer: AlbumOpacity?
    @Parameter(title: "Opacidad interior (automática si vacía)") var inner: AlbumOpacity?
    @Parameter(title: "Acción Hello") var home: SystemShortcut?
    @Parameter(title: "Abrir Reloj") var clock: SystemShortcut?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir Batería") var battery: SystemShortcut?
    @Parameter(title: "Abrir Clima") var weather: SystemShortcut?
    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$showHello
            \.$japanese
            \.$pastelWeather
            \.$style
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
    @MainActor private static var pendingRead: Task<InfoBattery, Never>?
    @MainActor static func read() async -> InfoBattery {
        if let pendingRead { return await pendingRead.value }
        let task = Task { @MainActor () -> InfoBattery in
            let d = UIDevice.current
            let previous = d.isBatteryMonitoringEnabled
            d.isBatteryMonitoringEnabled = true
            defer { d.isBatteryMonitoringEnabled = previous; pendingRead = nil }
            var native = d.batteryState
            var level = SmallInfoBatteryPolicy.level(d.batteryLevel)
            for _ in 0..<2 where native == .unknown || level == nil {
                try? await Task.sleep(nanoseconds: 50_000_000)
                native = d.batteryState
                level = SmallInfoBatteryPolicy.level(d.batteryLevel)
            }
            let plugged: Bool?
            switch native {
            case .charging, .full: plugged = true
            case .unplugged: plugged = false
            default: plugged = nil
            }
            let now = Date()
            let resolved = SmallInfoBatteryPolicy.resolve(native: plugged, event: SmallInfoBatteryEventStore.read(), at: now)
            let state = SmallInfoBatteryPolicy.state(level: level, plugged: resolved,
                                                   lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
            return InfoBattery(level: level, state: state)
        }
        pendingRead = task
        return await task.value
    }
    var asset: String? {
        switch state {
        case .charging: return "SmallInfoRecharge"
        case .saving: return "SmallInfoBatterySaving"
        case .critical: return "SmallInfoBatteryCritical"
        case .normal: return "SmallInfoBattery"
        case .unknown: return level == nil ? nil : "SmallInfoBattery"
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
        if !context.isPreview && WidgetInteraction.current(at: .now) == nil &&
           !SmallInfoBatteryPolicy.recentEvent(SmallInfoBatteryEventStore.read(), at: .now, maxAge: 60) {
            await WeatherService.shared.refreshIfDue(at: .now)
        }
        let now = Date()
        let cache = ForecastDisk.cached(at: now)
        let battery: InfoBattery = context.isPreview ? .unavailable : await InfoBattery.read()
        // Battery sample is not fabricated for future entries. WidgetKit may defer refresh.
        let deadline = min(now.addingTimeInterval(300), ForecastDisk.nextRefresh(at: now, cache: cache))
        var dates = [now]
        var minute = Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970/60)+1)*60)
        while minute < deadline && dates.count < 6 {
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
    var unified = false
    private let locale = Locale(identifier: "es_AR")
    // New palette sampled from the supplied icon screenshot: outer border
    // RGB 45/44/50, central panel RGB 51/51/63. Preserve the old palette.
    private var outerColor: Color { finish == .pastel ? Color(red: 45/255, green: 44/255, blue: 50/255) : Color(red: 57/255, green: 64/255, blue: 80/255) }
    private var innerColor: Color { finish == .pastel ? Color(red: 51/255, green: 51/255, blue: 63/255) : Color(red: 70/255, green: 77/255, blue: 95/255) }
    private let japaneseColor = Color(red: 157/255, green: 204/255, blue: 173/255)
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
    private func weatherAsset(_ glyph: String) -> String {
        let pastel = "SmallInfoWeatherPastel-" + glyph
        if config.pastelWeather && Bundle.main.url(forResource: pastel, withExtension: "png") != nil { return pastel }
        return "AlbumWeather-" + glyph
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
        .frame(height: 30*s, alignment: .center)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height)/220
            ZStack {
                if finish == .crystal {
                    WidgetSurfaceLayer(surface: .crystal, alpha: outer)
                } else if finish == .blur {
                    WidgetSurfaceLayer(surface: .blur)
                } else if unified && finish == .liquid {
                    Color.clear.glassEffect(.clear, in: ContainerRelativeShape())
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                ContainerRelativeShape().fill(outerColor.opacity(outer))
                VStack(spacing: 5*s) {
                    if config.showHello {
                        tap(config.home, label: "Hello") {
                        HStack(spacing: 4*s) {
                            image("Medium04-Info")
                                .frame(width: 49*s, height: 16*s)
                            if config.japanese {
                                Text("- こんにちは")
                                    .font(.system(size: 13*s, weight: .bold, design: .rounded))
                                    .foregroundStyle(japaneseColor)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(height: 22*s)
                        .padding(.horizontal, 11*s)
                    }
                    }
                    VStack(spacing: 0) {
                        tap(config.clock, label: "Abrir Reloj") {
                            Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(locale))
                                .font(InfoTypography.font(33*s))
                                .monospacedDigit()
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .frame(height: 40*s)
                        }
                        .padding(.bottom, 7*s)
                        tap(config.calendar, label: "Abrir Calendario") {
                            row("SmallInfoCalendar", "Hoy es " + date("EEEE d 'de' MMMM"), s)
                        }
                        .padding(.bottom, 5*s)
                        tap(config.battery, label: "Abrir Batería") {
                            row(entry.battery.asset, entry.battery.text, s)
                        }
                        .padding(.bottom, 9*s)
                        tap(config.weather, label: "Abrir Clima") {
                            let glyph = AlbumWeatherGlyph.asset(condition: entry.reading.appleCondition,
                                                               code: entry.reading.code, day: entry.reading.isDay)
                            row(glyph.map { weatherAsset($0) }, weatherText, s)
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
        .configurationDisplayName("Hello · Colorida original")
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

private struct SmallInfoPastelWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetSmallInfoPastel", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: .pastel)
        }
        .configurationDisplayName("Hello · Colorida nueva")
        .description("Nueva paleta basada en la referencia de iconos.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}
private struct SmallInfoUnifiedWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetSmallInfoUnified", intent: SmallInfoConfiguration.self, provider: SmallInfoProvider()) { entry in
            SmallInfoView(entry: entry, finish: entry.configuration.style, unified: true)
        }
        .configurationDisplayName("Hello · Unificada (experimental)")
        .description("Elegí Colorida original, nueva, Liquid Glass, Crystal o Blur desde Editar widget. El cristal depende de iOS.")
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
        SmallInfoPastelWidget()
        SmallInfoUnifiedWidget()
    }
}
