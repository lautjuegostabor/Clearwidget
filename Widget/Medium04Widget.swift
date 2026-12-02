import SwiftUI
import Foundation
import WidgetKit
import AppIntents
import UIKit

// Original Widgy export: Lokki, Medium Widget 1.
// The export uses independent 0...1600 horizontal/vertical design coordinates.
// PNGs are the original unmodified resources; no screenshot of the wallpaper.
struct Medium04Configuration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Clear Medium 04"
    @Parameter(title: "Acción principal") var home: SystemShortcut?
    @Parameter(title: "Abrir Calendario") var calendar: SystemShortcut?
    @Parameter(title: "Abrir Clima") var weather: SystemShortcut?
    @Parameter(title: "Opacidad del fondo", default: .full) var backgroundOpacity: AlbumOpacity
    @Parameter(title: "Opacidad de imágenes", default: .full) var imageOpacity: AlbumOpacity
    @Parameter(title: "Opacidad de botones", default: .full) var buttonOpacity: AlbumOpacity
    static var parameterSummary: some ParameterSummary {
        Summary {
            \.$home
            \.$calendar
            \.$weather
            \.$backgroundOpacity
            \.$imageOpacity
            \.$buttonOpacity
        }
    }
    init() {}
}

private struct Medium04Entry: TimelineEntry {
    let date: Date
    let reading: WeatherReading
    let configuration: Medium04Configuration
}

private struct Medium04Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Medium04Entry {
        Medium04Entry(date: .now, reading: .empty, configuration: Medium04Configuration())
    }
    func snapshot(for configuration: Medium04Configuration, in context: Context) async -> Medium04Entry {
        let now = Date()
        return Medium04Entry(date: now, reading: ForecastDisk.cached(at: now)?.reading(at: now) ?? .empty, configuration: configuration)
    }
    func timeline(for configuration: Medium04Configuration, in context: Context) async -> Timeline<Medium04Entry> {
        if !context.isPreview && WidgetInteraction.current(at: .now) == nil {
            await WeatherService.shared.refreshIfDue(at: .now)
        }
        let now = Date()
        let cache = ForecastDisk.cached(at: now)
        let next = ForecastDisk.nextRefresh(at: now, cache: cache)
        let midnight = Calendar.autoupdatingCurrent.dateInterval(of: .day, for: now)?.end ?? now.addingTimeInterval(3600)
        let nextHour = Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970 / 3600) + 1) * 3600)
        CWInstallGlassDescriptorHook()
        return Timeline(entries: [Medium04Entry(date: now, reading: cache?.reading(at: now) ?? .empty,
                                                configuration: configuration)],
                        policy: .after(min(next, min(midnight, nextHour))))
    }
}

private enum Medium04Material {
    case clear, glass, blur
}

private struct Medium04Raster: View {
    let name: String
    let fraction: Double
    var body: some View {
        if let url = Bundle.main.url(forResource: "Medium04-" + name, withExtension: "png"),
           let image = UIImage(contentsOfFile: url.path) {
            let output = alpha(image)
            Image(uiImage: output)
                .resizable()
                .widgetAccentedRenderingMode(.fullColor)
                .scaledToFit()
                .accessibilityHidden(true)
        } else {
            Color.clear.accessibilityHidden(true)
        }
    }
    private func alpha(_ image: UIImage) -> UIImage {
        let value = min(1, max(0, fraction))
        if value == 1 { return image }
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = image.scale
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size), blendMode: .normal, alpha: CGFloat(value))
        }
    }
}

private struct Medium04View: View {
    let entry: Medium04Entry
    let material: Medium04Material
    private let locale = Locale(identifier: "es_AR")

    // Explicit disjoint hit rectangles: upper-left Hello, upper-right date,
    // lower-left weather, entire right-hand clock indicator opens main action.
    // The original does not contain an interactive page navigator.
    @ViewBuilder private func action<V: View>(_ shortcut: SystemShortcut?, label: String, @ViewBuilder content: () -> V) -> some View {
        if let shortcut {
            Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                content().contentShape(.interaction, Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        } else {
            Button(intent: StayOnGlassSmall()) {
                content().contentShape(.interaction, Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
        }
    }

    private var weatherLabel: String {
        guard entry.reading.current != nil else { return "—" }
        return WeatherReading.degrees(entry.reading.current) + " " + GlassCondition.description(entry.reading.code)
    }

    var body: some View {
        GeometryReader { g in
            let x = g.size.width / 1600
            let y = g.size.height / 1600
            let c = entry.configuration
            ZStack(alignment: .topLeading) {
                // Source Fill is a white-to-15%-white gradient. Its original
                // intensity is moderated over the native material; no opaque matte.
                LinearGradient(colors: [Color.white.opacity(0.15 * c.backgroundOpacity.fraction),
                                        Color.white.opacity(0.0225 * c.backgroundOpacity.fraction)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(width: 1450*x, height: 1600*y)
                    .position(x: 875*x, y: 800*y)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)

                Medium04Raster(name: "Artwork", fraction: c.imageOpacity.fraction)
                    .frame(width: 1600*x, height: 1300*y)
                    .position(x: 800*x, y: 790*y)
                    .allowsHitTesting(false)

                action(c.home, label: "Inicio") {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                        Medium04Raster(name: "Info", fraction: c.imageOpacity.fraction)
                            .frame(width: 316*x, height: 260*y)
                            .position(x: 261*x, y: 316*y)
                    }
                    .frame(width: 800*x, height: 800*y)
                }
                .position(x: 400*x, y: 400*y)

                action(c.calendar, label: "Calendario") {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                        infoText(entry.date.formatted(.dateTime.day(.twoDigits).weekday(.wide).locale(locale)), x: x, y: y)
                            .position(x: 347.5*x, y: 270*y)
                    }.frame(width: 575*x, height: 800*y)
                }
                .position(x: 1087.5*x, y: 400*y)

                action(c.weather, label: "Clima") {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                        infoText(weatherLabel, x: x, y: y, alignment: .leading)
                            .position(x: 378*x, y: 530*y)
                    }.frame(width: 800*x, height: 800*y)
                }
                .position(x: 400*x, y: 1200*y)

                action(c.calendar, label: "Mes actual") {
                    ZStack(alignment: .topLeading) {
                        Color.clear
                        infoText(entry.date.formatted(.dateTime.month(.wide).locale(locale)), x: x, y: y)
                            .position(x: 347.5*x, y: 530*y)
                    }.frame(width: 575*x, height: 800*y)
                }
                .position(x: 1087.5*x, y: 1200*y)

                action(c.home, label: "Hora") {
                    ZStack {
                        Color.clear
                        Medium04Raster(name: "Indicator", fraction: c.buttonOpacity.fraction)
                            .frame(width: 220*x, height: 1600*y)
                        VStack(spacing: 0) {
                            Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).locale(locale))
                            Text(.currentDate, format: .dateTime.minute(.twoDigits).locale(locale))
                        }
                        .font(.system(size: min(78*x, 145*y), weight: .medium, design: .monospaced))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(width: 160*x)
                    }
                    .frame(width: 225*x, height: 1600*y)
                }
                .position(x: 1487.5*x, y: 800*y)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) { Color.clear }
        .background {
            // Native SwiftUI material, not a rasterized/simulated wallpaper.
            // Both host style-2 paths can look alike if iOS removes this layer.
            if material == .blur {
                ContainerRelativeShape()
                    .fill(.ultraThinMaterial)
                    .opacity(entry.configuration.backgroundOpacity.fraction)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private func infoText(_ text: String, x: CGFloat, y: CGFloat, alignment: Alignment = .trailing) -> some View {
        Text(text)
            // Compact Widgy font id 22 has no decoded name in the export.
            // Rounded system medium is a conservative fallback.
            .font(.system(size: min(62*x, 122*y), weight: .medium, design: .rounded))
            .foregroundStyle(.white.opacity(0.60))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(width: alignment == .leading ? 550*x : 440*x, height: 132*y, alignment: alignment)
    }
}

struct Medium04ClearWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetMedium04Clear", intent: Medium04Configuration.self, provider: Medium04Provider()) { entry in
            Medium04View(entry: entry, material: .clear)
        }
        .configurationDisplayName("Clear Medium 04 · Transparente")
        .description("Fecha, saludo, clima y reloj, con transparencia nativa.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

struct Medium04GlassWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetMedium04Glass", intent: Medium04Configuration.self, provider: Medium04Provider()) { entry in
            Medium04View(entry: entry, material: .glass)
        }
        .configurationDisplayName("Clear Medium 04 · Liquid Glass")
        .description("Mismo diseño con material óptico nativo de iOS.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}

struct Medium04BlurWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ClearWidgetMedium04Blur", intent: Medium04Configuration.self, provider: Medium04Provider()) { entry in
            Medium04View(entry: entry, material: .blur)
        }
        .configurationDisplayName("Clear Medium 04 · Blur")
        .description("Mismo diseño con desenfoque de material nativo.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
        .containerBackgroundRemovable(true)
    }
}
