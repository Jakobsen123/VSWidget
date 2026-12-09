import SwiftUI
import WidgetKit

@main
struct VSWidgetBundle: WidgetBundle {
    var body: some Widget {
        VSCodeWidget()
    }
}

struct VSCodeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "VSWidget", provider: Provider()) { entry in
            WidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
                .widgetURL(WidgetAction.launch.url)
        }
        .configurationDisplayName("VS Code")
        .description("Quick actions and recent projects for Visual Studio Code.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let projects: [RecentProject]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, projects: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let projects = RecentProjects.load()
        completion(Entry(date: .now, projects: projects.isEmpty && context.isPreview ? .preview : projects))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = Entry(date: .now, projects: RecentProjects.load())
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(10 * 60))))
    }
}

extension [RecentProject] {
    static let preview: [RecentProject] = [
        ("website", "~/Developer"), ("api-server", "~/Developer"), ("dotfiles", "~"),
        ("notes", "~/Documents"), ("game-jam", "~/Developer/2026"), ("scripts", "~/Developer"),
    ].map {
        RecentProject(name: $0.0, detail: $0.1, kind: .folder, isRemote: false, uri: URL(filePath: "/"))
    }
}

