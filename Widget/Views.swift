import SwiftUI
import WidgetKit

private let codeBlue = Color(red: 0.13, green: 0.53, blue: 0.94)

/// Tiles use the same fill styles as Apple's widgets, so they turn into glass
/// when the desktop widget style is set to clear or tinted.
private extension View {
    func tile(cornerRadius: CGFloat) -> some View {
        background(.fill.tertiary, in: .rect(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct WidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    var body: some View {
        switch family {
        case .systemSmall: SmallView()
        case .systemMedium: MediumView(projects: entry.projects)
        default: LargeView(projects: entry.projects)
        }
    }
}

struct SmallView: View {
    var body: some View {
        VStack(spacing: 8) {
            ActionTile(action: .newFile)
            ActionTile(action: .openFolder)
        }
    }
}

struct MediumView: View {
    let projects: [RecentProject]

    var body: some View {
        HStack(spacing: 14) {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                GridRow {
                    ActionTile(action: .newFile, compact: true)
                    ActionTile(action: .openFolder, compact: true)
                }
                GridRow {
                    ActionTile(action: .newWindow, compact: true)
                    ActionTile(action: .cloneRepo, compact: true)
                }
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                SectionHeader(title: "Recent")
                if projects.isEmpty {
                    EmptyRecents()
                } else {
                    ForEach(projects.prefix(3), id: \.self) { ProjectRow(project: $0, compact: true) }
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct LargeView: View {
    let projects: [RecentProject]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Recent Projects")
                Spacer()
                ForEach([WidgetAction.newFile, .openFolder, .newWindow], id: \.self) { CircleButton(action: $0) }
            }

            if projects.isEmpty {
                EmptyRecents()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 7) {
                    ForEach(projects.prefix(7), id: \.self) { ProjectRow(project: $0, compact: false) }
                }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Pieces

struct ActionTile: View {
    let action: WidgetAction
    var compact = false

    var body: some View {
        Link(destination: action.url) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: action.symbol)
                    .font(compact ? .title3 : .title2)
                    .foregroundStyle(codeBlue)
                    .widgetAccentable()
                Spacer(minLength: 2)
                Text(action.title)
                    .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(compact ? 8 : 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .tile(cornerRadius: compact ? 14 : 16)
        }
    }
}

struct CircleButton: View {
    let action: WidgetAction

    var body: some View {
        Link(destination: action.url) {
            Image(systemName: action.symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(codeBlue)
                .widgetAccentable()
                .frame(width: 30, height: 30)
                .background(.fill.tertiary, in: .circle)
        }
        .accessibilityLabel(action.title)
    }
}

struct ProjectRow: View {
    let project: RecentProject
    let compact: Bool

    var body: some View {
        Link(destination: WidgetAction.open(project.uri, isFolder: project.kind == .folder).url) {
            HStack(spacing: compact ? 7 : 10) {
                Image(systemName: project.symbol)
                    .font(.system(size: compact ? 11 : 14))
                    .foregroundStyle(codeBlue)
                    .widgetAccentable()
                    .frame(width: compact ? 22 : 30, height: compact ? 22 : 30)
                    .tile(cornerRadius: compact ? 7 : 9)

                VStack(alignment: .leading, spacing: 0) {
                    Text(project.name)
                        .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(project.detail)
                        .font(compact ? .caption2 : .caption)
                        .foregroundStyle(.secondary)
                        .truncationMode(.middle)
                }
                .lineLimit(1)

                Spacer(minLength: 0)
            }
            .contentShape(.rect)
        }
    }
}

struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

struct EmptyRecents: View {
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.title3)
                .foregroundStyle(.tertiary)
            Text("No recent projects")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview(as: .systemSmall) { VSCodeWidget() } timeline: { Entry(date: .now, projects: .preview) }
#Preview(as: .systemMedium) { VSCodeWidget() } timeline: { Entry(date: .now, projects: .preview) }
#Preview(as: .systemLarge) { VSCodeWidget() } timeline: { Entry(date: .now, projects: .preview) }
