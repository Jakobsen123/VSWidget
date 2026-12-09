import AppKit
import SwiftUI
import WidgetKit

/// The app has no Dock icon. The widget opens `vswidget://` URLs, the app does the
/// thing that needs a real process (file panels, launching VS Code) and quits again.
/// Opened by hand, it shows a small window explaining how to add the widget.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var handledURL = false
    private var openedAtLaunch = false
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        WidgetCenter.shared.reloadAllTimelines()

        // URL launches deliver the URL right after launch; give it a moment before
        // deciding the user opened the app directly.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
            if !handledURL {
                openedAtLaunch = true
                showWindow()
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        handledURL = true
        // A slow launch can show the window before the URL arrives; it wasn't wanted.
        if openedAtLaunch {
            openedAtLaunch = false
            window?.orderOut(nil)
        }
        guard let action = urls.lazy.compactMap(WidgetAction.init(url:)).first else { return }

        Task {
            await VSCode.perform(action)
            // Let VS Code update its recent list, then refresh the widget.
            try? await Task.sleep(for: .seconds(3))
            WidgetCenter.shared.reloadAllTimelines()
            if window?.isVisible != true { NSApp.terminate(nil) }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showWindow()
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func showWindow() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: AboutView()))
            window.title = "VSWidget"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
