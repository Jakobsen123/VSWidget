import Foundation
import SQLite3

struct RecentProject: Hashable, Sendable {
    enum Kind: Sendable { case folder, workspace, file }

    let name: String
    let detail: String
    let kind: Kind
    let isRemote: Bool
    /// A file:// URL, or a vscode-remote:// URI for remote projects.
    let uri: URL

    var symbol: String {
        if isRemote { return "server.rack" }
        switch kind {
        case .folder: return "folder.fill"
        case .workspace: return "square.stack.3d.up.fill"
        case .file: return "doc.text.fill"
        }
    }
}

/// Reads the "Open Recent" list straight from VS Code's own storage.
enum RecentProjects {
    static func load(limit: Int = 8) -> [RecentProject] {
        for dir in storageDirectories {
            let entries = entriesFromDatabase(in: dir) ?? entriesFromMenubar(in: dir) ?? []
            let projects = entries.compactMap(project(from:))
            if !projects.isEmpty { return Array(projects.prefix(limit)) }
        }
        return []
    }

    private static var storageDirectories: [URL] {
        // getpwuid gives the real home folder, not the sandbox container.
        let home = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        let support = URL(filePath: home).appending(path: "Library/Application Support")
        return ["Code", "Code - Insiders"].map {
            support.appending(path: $0).appending(path: "User/globalStorage")
        }
    }

    // MARK: Sources

    private struct Entry {
        var uri: String
        var kind: RecentProject.Kind
        var remoteAuthority: String?
    }

    /// Newer and most VS Code installs keep the list in state.vscdb.
    private static func entriesFromDatabase(in dir: URL) -> [Entry]? {
        let path = dir.appending(path: "state.vscdb").path(percentEncoded: false)
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return nil }

        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        let query = "SELECT value FROM ItemTable WHERE key = 'history.recentlyOpenedPathsList'"
        guard sqlite3_prepare_v2(db, query, -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW,
              let bytes = sqlite3_column_blob(statement, 0)
        else { return nil }

        let data = Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, 0)))
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let list = json["entries"] as? [[String: Any]]
        else { return nil }

        return list.compactMap { item in
            let remote = item["remoteAuthority"] as? String
            if let uri = item["folderUri"] as? String {
                return Entry(uri: uri, kind: .folder, remoteAuthority: remote)
            }
            if let workspace = item["workspace"] as? [String: Any], let uri = workspace["configPath"] as? String {
                return Entry(uri: uri, kind: .workspace, remoteAuthority: remote)
            }
            if let uri = item["fileUri"] as? String {
                return Entry(uri: uri, kind: .file, remoteAuthority: remote)
            }
            return nil
        }
    }

    /// Fallback: VS Code also caches the File > Open Recent menu in storage.json.
    private static func entriesFromMenubar(in dir: URL) -> [Entry]? {
        guard let data = try? Data(contentsOf: dir.appending(path: "storage.json")),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let menubar = json["lastKnownMenubarData"] as? [String: Any],
              let menus = menubar["menus"] as? [String: Any],
              let file = menus["File"] as? [String: Any],
              let items = file["items"] as? [[String: Any]],
              let recentMenu = items.first(where: { $0["id"] as? String == "submenuitem.MenubarRecentMenu" }),
              let submenu = recentMenu["submenu"] as? [String: Any],
              let recentItems = submenu["items"] as? [[String: Any]]
        else { return nil }

        return recentItems.compactMap { item in
            let kind: RecentProject.Kind
            switch item["id"] as? String {
            case "openRecentFolder": kind = .folder
            case "openRecentWorkspace": kind = .workspace
            case "openRecentFile": kind = .file
            default: return nil
            }
            guard let uri = item["uri"] as? [String: Any],
                  let scheme = uri["scheme"] as? String,
                  let path = uri["path"] as? String
            else { return nil }

            var components = URLComponents()
            components.scheme = scheme
            components.host = (uri["authority"] as? String) ?? ""
            components.path = path
            guard let string = components.string else { return nil }
            return Entry(uri: string, kind: kind, remoteAuthority: item["remoteAuthority"] as? String)
        }
    }

    // MARK: Mapping

    private static func project(from entry: Entry) -> RecentProject? {
        guard let url = URL(string: entry.uri) else { return nil }
        let path = url.path(percentEncoded: false)
        guard !path.isEmpty else { return nil }

        var name = (path as NSString).lastPathComponent
        if entry.kind == .workspace {
            name = (name as NSString).deletingPathExtension
        }

        switch url.scheme {
        case "file":
            return RecentProject(
                name: name,
                detail: abbreviateHome((path as NSString).deletingLastPathComponent),
                kind: entry.kind,
                isRemote: false,
                uri: URL(filePath: path)
            )
        case "vscode-remote":
            let authority = entry.remoteAuthority
                ?? url.host(percentEncoded: false)
                ?? url.host()?.removingPercentEncoding
            guard let authority else { return nil }
            return RecentProject(
                name: name,
                detail: describeRemote(authority),
                kind: entry.kind,
                isRemote: true,
                uri: remoteURI(authority: authority, path: path)
            )
        default:
            return nil
        }
    }

    private static func remoteURI(authority: String, path: String) -> URL {
        // Same shape VS Code uses itself, e.g. vscode-remote://ssh-remote%2Bhost/path
        let host = authority.replacingOccurrences(of: "+", with: "%2B")
        let encodedPath = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        return URL(string: "vscode-remote://" + host + encodedPath)!
    }

    private static func abbreviateHome(_ path: String) -> String {
        let home = getpwuid(getuid()).flatMap { String(validatingCString: $0.pointee.pw_dir) } ?? ""
        if !home.isEmpty, path.hasPrefix(home) {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }

    private static func describeRemote(_ authority: String) -> String {
        let parts = authority.split(separator: "+", maxSplits: 1).map(String.init)
        let host = parts.count > 1 ? parts[1] : ""
        switch parts.first {
        case "ssh-remote": return "SSH: \(host)"
        case "wsl": return "WSL: \(host)"
        case "tunnel": return "Tunnel: \(host)"
        case "codespaces": return "Codespaces"
        case "dev-container", "attached-container": return "Dev Container"
        default: return authority
        }
    }
}
