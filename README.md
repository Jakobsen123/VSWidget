# VSWidget

A desktop widget for Visual Studio Code on macOS.

- **Small**: New File, Open Folder
- **Medium**: New File, Open Folder, New Window, Clone Repo, and your three most recent projects
- **Large**: your recent projects, click one to open it

Recent projects come straight from VS Code's own "Open Recent" list, so they show up in the same order, SSH remotes included.

Requires macOS 26 or later.

## Install

1. Download the `.dmg` file from the [latest release](https://github.com/Jakobsen123/VSWidget/releases/latest).
2. Open it and drag VSWidget into Applications.
3. Open VSWidget from Applications. The app isn't notarized by Apple, so the first time macOS will say it can't be verified. Click **Done**, then go to **System Settings > Privacy & Security**, scroll down and click **Open Anyway**.
4. Right-click the desktop, choose **Edit Widgets** and search for **VS Code**.

You only have to do step 3 once.

### Build it yourself

Open `VSWidget.xcodeproj` in Xcode and build, or run:

```sh
scripts/make-dmg.sh
```

That builds the app and writes a disk image to `dist/`. The project signs to run locally, so you don't need a developer account.

### Releasing

Push a version tag and GitHub Actions builds the disk image and publishes a release:

```sh
git tag v1.1.0
git push origin v1.1.0
```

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
