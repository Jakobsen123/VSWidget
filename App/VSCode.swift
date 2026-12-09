import AppKit

@MainActor
enum VSCode {
    static let bundleIDs = ["com.microsoft.VSCode", "com.microsoft.VSCodeInsiders"]

    static var appURL: URL? {
        bundleIDs.lazy.compactMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) }.first
    }

    static func perform(_ action: WidgetAction) async {
        guard let appURL else {
            showMissingAlert()
            return
        }

        switch action {
        case .newFile:
            if let file = askForNewFile() {
                await open(file, with: appURL)
            }
        case .openFolder:
            if let folder = askForFolder() {
                await open(folder, with: appURL)
            }
        case .newWindow:
            runCLI(appURL: appURL, arguments: ["--new-window"])
        case .cloneRepo:
            if let repo = askForRepoURL(),
               let url = URL(string: "vscode://vscode.git/clone?url=" + (repo.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? repo)) {
                await open(url, with: appURL)
            }
        case .launch:
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            _ = try? await NSWorkspace.shared.openApplication(at: appURL, configuration: config)
        case .open(let uri, let isFolder):
            if uri.isFileURL {
                await open(uri, with: appURL)
            } else {
                runCLI(appURL: appURL, arguments: [isFolder ? "--folder-uri" : "--file-uri", uri.absoluteString])
            }
        }
    }

    // MARK: Panels

    private static let lastFolderKey = "LastFolder"

    private static var lastFolder: URL? {
        get { UserDefaults.standard.url(forKey: lastFolderKey) }
        set { UserDefaults.standard.set(newValue, forKey: lastFolderKey) }
    }

    private static func askForNewFile() -> URL? {
        NSApp.activate()
        let panel = NSSavePanel()
        panel.title = "New File"
        panel.prompt = "Create"
        panel.nameFieldLabel = "File name:"
        panel.nameFieldStringValue = "untitled.txt"
        panel.canCreateDirectories = true
        panel.directoryURL = lastFolder
        guard panel.runModal() == .OK, let url = panel.url else { return nil }

        lastFolder = url.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: url.path) {
            FileManager.default.createFile(atPath: url.path, contents: nil)
        }
        return url
    }

    private static func askForFolder() -> URL? {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.title = "Open Folder"
        panel.prompt = "Open"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = lastFolder
        guard panel.runModal() == .OK, let url = panel.url else { return nil }

        lastFolder = url.deletingLastPathComponent()
        return url
    }

    private static func askForRepoURL() -> String? {
        NSApp.activate()
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 300, height: 24))
        field.placeholderString = "https://github.com/user/repo.git"
        if let clipboard = NSPasteboard.general.string(forType: .string),
           clipboard.hasPrefix("https://") || clipboard.hasPrefix("git@") {
            field.stringValue = clipboard.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let alert = NSAlert()
        alert.messageText = "Clone Repository"
        alert.informativeText = "Enter the URL of the repository to clone in VS Code."
        alert.accessoryView = field
        alert.addButton(withTitle: "Clone")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = field

        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private static func showMissingAlert() {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Visual Studio Code isn't installed"
        alert.informativeText = "VSWidget couldn't find VS Code. Install it from code.visualstudio.com and try again."
        alert.runModal()
    }

    // MARK: Launching

    private static func open(_ url: URL, with appURL: URL) async {
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        _ = try? await NSWorkspace.shared.open([url], withApplicationAt: appURL, configuration: config)
    }

    /// Uses the `code` command bundled inside VS Code, which works whether or not it's running.
    private static func runCLI(appURL: URL, arguments: [String]) {
        let cli = appURL.appending(path: "Contents/Resources/app/bin/code")
        let process = Process()
        process.executableURL = cli
        process.arguments = arguments
        do {
            try process.run()
        } catch {
            NSWorkspace.shared.openApplication(at: appURL, configuration: .init())
        }
    }
}
