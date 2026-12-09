import Foundation

/// Actions the widget asks the VSWidget app to perform through the `vswidget://` URL scheme.
enum WidgetAction: String, CaseIterable, Sendable {
    case newFile = "new-file"
    case openFolder = "open-folder"
    case newWindow = "new-window"
    case cloneRepo = "clone"

    var url: URL { URL(string: "vswidget://\(rawValue)")! }

    var title: String {
        switch self {
        case .newFile: "New File"
        case .openFolder: "Open Folder"
        case .newWindow: "New Window"
        case .cloneRepo: "Clone Repo"
        }
    }

    var symbol: String {
        switch self {
        case .newFile: "doc.badge.plus"
        case .openFolder: "folder.badge.plus"
        case .newWindow: "macwindow.badge.plus"
        case .cloneRepo: "arrow.triangle.branch"
        }
    }

    init?(url: URL) {
        guard url.scheme == "vswidget", let host = url.host() else { return nil }
        self.init(rawValue: host)
    }
}
