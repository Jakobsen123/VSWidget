import SwiftUI

struct AboutView: View {
    private let installed = VSCode.appURL != nil

    var body: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)

            VStack(spacing: 4) {
                Text("VSWidget")
                    .font(.title2.weight(.semibold))
                Text("Right-click your desktop, choose Edit Widgets, and search for VS Code.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Label(
                installed ? "Visual Studio Code found" : "Visual Studio Code not found",
                systemImage: installed ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
            )
            .font(.callout)
            .foregroundStyle(installed ? .green : .orange)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .glassEffect(.regular, in: .capsule)

            Text("You can close this window. The widget opens this app on its own when it needs to.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(32)
        .frame(width: 360)
    }
}
