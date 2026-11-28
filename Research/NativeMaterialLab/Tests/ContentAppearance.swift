import AppIntents
import SwiftUI
import WidgetKit

private let sample = "CANDIDATE"

private struct Configuration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Material comparison"
}

private struct Entry: TimelineEntry {
    let date: Date
    let source: String
}

private struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, source: "PLACEHOLDER") }
    func snapshot(for configuration: Configuration, in context: Context) async -> Entry { Entry(date: .now, source: "SNAPSHOT") }
    func timeline(for configuration: Configuration, in context: Context) async -> Timeline<Entry> {
        Timeline(entries: [Entry(date: .now, source: "TIMELINE")], policy: .never)
    }
}

private struct ComparisonContent: View {
    let entry: Entry
    @Environment(\.widgetRenderingMode) private var mode
    private var content: some View {
        Text((mode == .fullColor ? "FULL" : mode == .accented ? "ACCENT" : "OTHER") + "\n" + entry.source)
            .multilineTextAlignment(.center)
            .unredacted()
            .font(.caption.monospaced().bold())
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    var body: some View {
        Group {
            if sample == "CANDIDATE" && mode == .fullColor {
                content.glassEffect(.clear, in: ContainerRelativeShape())
            } else {
                content
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

@main
struct ComparisonWidget: Widget {
    init() { CWLabInstall() }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: sample == "CLEAR" ? "CWLabContentGlass" : "CWLabExactGlass",
                               intent: Configuration.self, provider: Provider()) { entry in
            ComparisonContent(entry: entry)
        }
        .configurationDisplayName("Exact Glass")
        .description("Appearance comparison")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
        .preferredBackgroundStyle(sample == "CLEAR" ? .transparent : .blur)
    }
}
