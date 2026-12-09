# VSWidget

A desktop widget for Visual Studio Code on macOS.

- **Small**: New File, Open Folder
- **Medium**: New File, Open Folder, New Window, Clone Repo, and your three most recent projects
- **Large**: your recent projects, click one to open it

Recent projects come straight from VS Code's own "Open Recent" list, so they show up in the same order, SSH remotes included.

Requires macOS 26 or later.

## Install

1. Clone the repo and open `VSWidget.xcodeproj` in Xcode.
2. Build the `VSWidget` scheme in Release (Product > Archive, or just Build) and copy `VSWidget.app` into `/Applications`.
3. Open VSWidget once, then right-click the desktop, choose **Edit Widgets** and search for **VS Code**.

From the terminal:

```sh
xcodebuild -project VSWidget.xcodeproj -scheme VSWidget -configuration Release -derivedDataPath build
cp -R build/Build/Products/Release/VSWidget.app /Applications/
open /Applications/VSWidget.app
```

The project signs to run locally, so you don't need a developer account. If you'd rather sign with your own team, set it in the Signing & Capabilities tab.

## How it works

Widgets can't show file dialogs or launch other apps, so the widget opens `vswidget://` links and the VSWidget app does the work:

| Link | What happens |
| --- | --- |
| `vswidget://new-file` | Asks where to save a new file, creates it and opens it in VS Code |
| `vswidget://open-folder` | Shows a folder picker and opens the folder in VS Code |
| `vswidget://new-window` | Runs `code --new-window` |
| `vswidget://clone` | Asks for a repository URL (prefilled from the clipboard) and hands it to VS Code's clone flow |
| `vswidget://open?uri=…` | Opens a recent project (remote ones through `code --folder-uri`) |
| `vswidget://launch` | Brings VS Code to the front, used when you click the widget background |

The app has no Dock icon and quits as soon as it's done.

The widget reads `~/Library/Application Support/Code/User/globalStorage` (read-only) to get the recent list. VS Code Insiders is supported too.

## Project layout

```
App/        the small helper app that handles vswidget:// links
Widget/     the widget extension and the recent-projects reader
Shared/     the actions both sides know about
scripts/    make-icon.swift, which renders the app icon
project.yml XcodeGen spec (run `xcodegen` after adding files)
```

## License

MIT
