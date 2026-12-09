import Foundation

/// Everything the widget can ask for, sent to the VSWidget app as a `vswidget://` link.
enum WidgetAction: Hashable, Sendable {
    case newFile
    case openFolder
    case newWindow
    case cloneRepo
    /// Bring VS Code to the front (tapping the widget background).
    case launch
    /// Open a recent project: a file:// URL or a vscode-remote:// URI.
    case open(URL, isFolder: Bool)

    var url: URL {
        switch self {
        case .newFile: URL(string: "vswidget://new-file")!
        case .openFolder: URL(string: "vswidget://open-folder")!
        case .newWindow: URL(string: "vswidget://new-window")!
        case .cloneRepo: URL(string: "vswidget://clone")!
        case .launch: URL(string: "vswidget://launch")!
        case .open(let target, let isFolder): Self.openLink(for: target, isFolder: isFolder)
        }
    }

    private static func openLink(for target: URL, isFolder: Bool) -> URL {
        var components = URLComponents(string: "vswidget://open")!
        components.queryItems = [
            URLQueryItem(name: "uri", value: target.absoluteString),
            URLQueryItem(name: "folder", value: isFolder ? "1" : "0"),
        ]
        return components.url!
    }

    init?(url: URL) {
        guard url.scheme == "vswidget" else { return nil }
        switch url.host() {
        case "new-file": self = .newFile
        case "open-folder": self = .openFolder
        case "new-window": self = .newWindow
        case "clone": self = .cloneRepo
        case "launch": self = .launch
        case "open":
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let value = items.first(where: { $0.name == "uri" })?.value
            guard let value, let target = URL(string: value),
                  target.scheme == "file" || target.scheme == "vscode-remote"
            else { return nil }
            self = .open(target, isFolder: items.first(where: { $0.name == "folder" })?.value == "1")
        default: return nil
        }
    }

    var title: String {
        switch self {
        case .newFile: "New File"
        case .openFolder: "Open Folder"
        case .newWindow: "New Window"
        case .cloneRepo: "Clone Repo"
        case .launch, .open: "Open"
        }
    }

    var symbol: String {
        switch self {
        case .newFile: "doc.badge.plus"
        case .openFolder: "folder.badge.plus"
        case .newWindow: "macwindow.badge.plus"
        case .cloneRepo: "arrow.triangle.branch"
        case .launch, .open: "arrow.up.forward.app"
        }
    }
}
