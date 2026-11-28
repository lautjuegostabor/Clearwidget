import AppIntents
import SwiftUI
import WidgetKit

private struct LabEntry: TimelineEntry { let date: Date }
private struct ExactMaterialIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Cristal original"
}
private struct ExactMaterialProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LabEntry { CWLabInstall(); return LabEntry(date: .now) }
    func snapshot(for configuration: ExactMaterialIntent, in context: Context) async -> LabEntry {
        CWLabInstall()
        return LabEntry(date: .now)
    }
    func timeline(for configuration: ExactMaterialIntent, in context: Context) async -> Timeline<LabEntry> {
        CWLabInstall()
        return Timeline(entries: [LabEntry(date: .now)], policy: .never)
    }
}
private struct LabContent: View {
    @Environment(\.widgetRenderingMode) private var rendering
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    let entry: LabEntry
    private var renderingName: String {
        switch rendering {
        case .fullColor: return "fullColor"
        case .accented: return "accented"
        case .vibrant: return "vibrant"
        default: return "otro"
        }
    }
    private func traceURL() -> URL? {
        let context = "\(renderingName) content=\(colorScheme == .light ? "light" : "dark") background=\(showsBackground) entry=\(entry.date.timeIntervalSince1970)"
        let report = CWLabRenderReport(context)
        let bytes = Data(report.utf8)
        guard bytes.count <= 6500 else { return nil }
        var parts = URLComponents()
        parts.scheme = "cwmateralab"
        parts.host = "trace"
        parts.queryItems = [URLQueryItem(name: "data", value: bytes.base64EncodedString())]
        return parts.url
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "circle.lefthalf.filled").font(.title2)
            Text("Cristal original").font(.headline)
            Text(renderingName).font(.caption.monospaced())
            Text(entry.date, style: .time).font(.caption2)
            Text("Toca para copiar").font(.caption2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(traceURL())
    }
}
private struct ExactGlassLabWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "CWLabExactGlass", intent: ExactMaterialIntent.self, provider: ExactMaterialProvider()) { entry in
            LabContent(entry: entry)
        }
        .configurationDisplayName("Lab · Cristal original")
        .description("Material nativo sin compensación. Toca para abrir el registro pasivo.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}
@main
struct NativeMaterialLabWidgets: WidgetBundle {
    init() { CWLabInstall() }
    var body: some Widget { ExactGlassLabWidget() }
}
