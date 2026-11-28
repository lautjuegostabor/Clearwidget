import AppIntents
import SwiftUI
import WidgetKit

private enum LabVariant: String {
    case exact = "CWLabExactGlass"
    case lightScheme = "CWLabExactLightScheme"
    case darkScheme = "CWLabExactDarkScheme"
    case vibrant = "CWLabExactVibrant"
    case accented = "CWLabExactAccented"
    case both = "CWLabExactBoth"
    case fixed = "CWLabExactFixedBackground"
    case system = "CWLabSystem"
    case clear = "CWLabClear"
    case blur = "CWLabBlur"
    case glass = "CWLabGlass"
    case clear08 = "CWLabClearTint08"
    case clear16 = "CWLabClearTint16"
    case lightBlur50 = "CWLabLightBlur50"
    case lightBlur85 = "CWLabLightBlur85"
    case hostGlassSmall = "CWLabNativeSDKSmall"
    case hostGlassMedium = "CWLabNativeSDKMedium"

    var preferredScheme: ColorScheme? {
        switch self {
        case .lightScheme: return .light
        case .darkScheme: return .dark
        default: return nil
        }
    }

    var label: String {
        switch self {
        case .exact: return "Cristal original"
        case .lightScheme: return "Cristal claro"
        case .darkScheme: return "Cristal oscuro"
        case .vibrant: return "Vibrante"
        case .accented: return "Acentuado"
        case .both: return "Combinado"
        case .fixed: return "Fondo fijo"
        case .system: return "Sistema"
        case .clear: return "Clear"
        case .blur: return "Blur"
        case .glass: return "Cristal del sistema"
        case .clear08: return "Clear + 8%"
        case .clear16: return "Clear + 16%"
        case .lightBlur50: return "Blur suave 50%"
        case .lightBlur85: return "Blur suave 85%"
        case .hostGlassSmall, .hostGlassMedium: return "Material de Apple"
        }
    }
}

private struct LabEntry: TimelineEntry { let date: Date }
private struct LabProvider: TimelineProvider {
    func placeholder(in context: Context) -> LabEntry { LabEntry(date: Date()) }
    func getSnapshot(in context: Context, completion: @escaping (LabEntry) -> Void) {
        completion(LabEntry(date: Date()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LabEntry>) -> Void) {
        completion(Timeline(entries: [LabEntry(date: Date())], policy: .never))
    }
}

private struct LabContent: View {
    let variant: LabVariant
    @Environment(\.widgetRenderingMode) private var rendering
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    private var renderingName: String {
        switch rendering {
        case .fullColor: return "fullColor"
        case .accented: return "accented"
        case .vibrant: return "vibrant"
        default: return "otro"
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "circle.lefthalf.filled")
                .font(.title2)
            Text(variant.label).font(.headline)
            Text(renderingName).font(.caption.monospaced())
            Text(showsBackground ? "Fondo visible" : "Fondo oculto").font(.caption2)
            Text("Contenido: " + (colorScheme == .light ? "claro" : "oscuro")).font(.caption2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            switch variant {
            case .system:
                Color.gray.opacity(0.2)
            case .clear08:
                Color.white.opacity(0.08)
            case .clear16:
                Color.white.opacity(0.16)
            case .lightBlur50:
                Rectangle().fill(.ultraThinMaterial).opacity(0.50)
            case .lightBlur85:
                Rectangle().fill(.ultraThinMaterial).opacity(0.85)
            default:
                Color.clear
            }
        }
    }
}

private func labConfiguration(_ variant: LabVariant) -> some WidgetConfiguration {
    StaticConfiguration(kind: variant.rawValue, provider: LabProvider()) { _ in
        LabContent(variant: variant)
    }
    .configurationDisplayName("Lab · " + variant.label)
    .description("Prueba independiente de material y renderizado.")
    .supportedFamilies([.systemSmall, .systemMedium])
    .containerBackgroundRemovable(true)
}

private struct SystemLabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.system) }
}
private struct ClearLabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.clear) }
}
private struct BlurLabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.blur) }
}
private struct Clear08LabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.clear08) }
}
private struct Clear16LabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.clear16) }
}
private struct LightBlur50LabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.lightBlur50) }
}
private struct LightBlur85LabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.lightBlur85) }
}
private struct GlassLabWidget: Widget {
    var body: some WidgetConfiguration { labConfiguration(.glass) }
}

// Native WidgetKit configuration; neither kind enters the legacy descriptor patch.
private func hostGlassConfiguration(_ variant: LabVariant, family: WidgetFamily) -> some WidgetConfiguration {
    StaticConfiguration(kind: variant.rawValue, provider: LabProvider()) { _ in
        LabContent(variant: variant)
    }
    .configurationDisplayName(family == .systemSmall ? "Lab · Material Apple S" : "Lab · Material Apple M")
    .description("Solicita únicamente el material del sistema, sin filtros de SwiftUI.")
    .supportedFamilies([family])
    .preferredBackgroundStyle(.blur)
}
private struct HostGlassSmallLabWidget: Widget {
    var body: some WidgetConfiguration { hostGlassConfiguration(.hostGlassSmall, family: .systemSmall) }
}
private struct HostGlassMediumLabWidget: Widget {
    var body: some WidgetConfiguration { hostGlassConfiguration(.hostGlassMedium, family: .systemMedium) }
}

private struct ExactMaterialIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Cristal original"
}
private struct ExactMaterialProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LabEntry { LabEntry(date: .now) }
    func snapshot(for configuration: ExactMaterialIntent, in context: Context) async -> LabEntry { LabEntry(date: .now) }
    func timeline(for configuration: ExactMaterialIntent, in context: Context) async -> Timeline<LabEntry> {
        Timeline(entries: [LabEntry(date: .now)], policy: .never)
    }
}
private func traceURL() -> URL? {
    let payload = Data(CWLabTraceReport().utf8).base64EncodedString()
    guard payload.utf8.count <= 5700 else { return nil }
    var parts = URLComponents()
    parts.scheme = "cwmateralab"
    parts.host = "trace"
    parts.queryItems = [URLQueryItem(name: "data", value: payload)]
    return parts.url
}
private struct ExactGlassLabWidget: Widget {
    let variant: LabVariant
    init() { self.variant = .exact }
    init(variant: LabVariant) { self.variant = variant }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: variant.rawValue, intent: ExactMaterialIntent.self, provider: ExactMaterialProvider()) { _ in
            LabContent(variant: variant)
                .widgetURL(traceURL())
                .preferredColorScheme(variant.preferredScheme)
        }
        .configurationDisplayName("Lab · " + variant.label)
        .description("Cristal nativo sin compensación. Toca para abrir el informe del descriptor.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
@main
struct NativeMaterialLabWidgets: WidgetBundle {
    init() { CWLabInstall() }
    var body: some Widget {
        ExactGlassLabWidget(variant: .exact)
        ExactGlassLabWidget(variant: .lightScheme)
        ExactGlassLabWidget(variant: .darkScheme)
        SystemLabWidget()
        ClearLabWidget()
        BlurLabWidget()
        HostGlassSmallLabWidget()
        HostGlassMediumLabWidget()
    }
}
