import AppIntents
import SwiftUI
import WidgetKit

private let sample = "CANDIDATE"

private struct Configuration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Material comparison"
}

private struct Entry: TimelineEntry {
    let date: Date
}

private struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }
    func snapshot(for configuration: Configuration, in context: Context) async -> Entry { Entry(date: .now) }
    func timeline(for configuration: Configuration, in context: Context) async -> Timeline<Entry> {
        Timeline(entries: [Entry(date: .now)], policy: .never)
    }
}

private struct ComparisonContent: View {
    @Environment(\.widgetRenderingMode) private var mode
    private var content: some View {
        Text(mode == .fullColor ? "FULL" : mode == .accented ? "ACCENT" : "OTHER")
            .font(.caption.monospaced().bold())
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .containerBackground(for: .widget) { Color.clear }
    }
    var body: some View {
        if sample == "CANDIDATE" && mode == .fullColor {
            content.glassEffect(.clear, in: ContainerRelativeShape())
        } else {
            content
        }
    }
}

@main
struct ComparisonWidget: Widget {
    init() { CWLabInstall() }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: sample == "HOST" ? "CWLabExactGlass" : "CWLabContentGlass",
                               intent: Configuration.self, provider: Provider()) { _ in
            ComparisonContent()
        }
        .configurationDisplayName("Exact Glass")
        .description("Appearance comparison")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .preferredBackgroundStyle(sample == "HOST" ? .blur : .transparent)
    }
}
