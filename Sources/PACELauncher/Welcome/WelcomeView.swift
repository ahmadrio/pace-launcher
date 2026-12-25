import AppKit
import PACELauncherCore
import SwiftUI

/// First-launch window: where PACE lives, how to open it, which
/// permissions it uses and why, and the update setting.
struct WelcomeView: View {
    let status: PermissionStatus
    let settings: SettingsStore
    let hotKeys: HotKeyCenter
    let version: String
    let openPermission: (PermissionKind) -> Void
    let openLauncher: () -> Void
    let openShortcuts: () -> Void
    let done: () -> Void

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 64, height: 64)
                Text("Welcome to PACE Launcher").font(.title2.bold())
                Text("Version \(version)").foregroundStyle(.secondary)
            }

            WelcomeCard {
                Label("PACE lives in the menu bar. It has no Dock icon.", systemImage: "menubar.rectangle")
                launcherLine
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Permissions").font(.headline)
                    Text("Each one is only needed for the features under its name. You can grant them later.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 14)
                WelcomeCard {
                    ForEach(status.rows) { row in
                        if row.id != status.rows.first?.id { Divider() }
                        PermissionRowView(row: row) { openPermission(row.kind) }
                    }
                }
            }

            WelcomeCard {
                Toggle(isOn: $settings.data.checkForUpdates) {
                    toggleLabel("Check for updates automatically", detail: UpdateChecker.explanation)
                }
                .accessibilityIdentifier("welcome-check-updates")
                if LoginItem.isInstalled {
                    Divider()
                    Toggle(isOn: Binding(
                        get: { LoginItem.isEnabled },
                        set: { LoginItem.setEnabled($0) }
                    )) {
                        toggleLabel("Launch at login")
                    }
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Text("Open this window again from the menu bar or with “Welcome & Permissions” in the launcher.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button(action: openLauncher) { Text("Open Launcher").frame(maxWidth: .infinity) }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier("welcome-open-launcher")
                Button(action: done) { Text("Done").frame(maxWidth: .infinity) }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("welcome-done")
            }
            .controlSize(.extraLarge)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 20)
        .frame(width: 560)
    }

    private func toggleLabel(_ title: String, detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.body)
            if let detail {
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private var launcherLine: some View {
        let entry = hotKeys.entries.first { $0.name == ShortcutID.launcher.rawValue }
        let combo = entry?.combo.displayString ?? "the launcher shortcut"
        Label("Press \(combo) anywhere to open the launcher.", systemImage: "command")
        if case .unavailable? = entry?.status {
            HStack {
                Text("\(combo) is used by another app.").foregroundStyle(.orange)
                Button("Change Shortcut…", action: openShortcuts)
            }
            .padding(.leading, 28)
        }
    }
}

/// A group of rows, like a section of a grouped form.
private struct WelcomeCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.quinary, in: .rect(cornerRadius: 18))
    }
}

private struct PermissionRowView: View {
    let row: PermissionRow
    let open: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: row.kind.symbol)
                .font(.system(size: 16))
                .frame(width: 24)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.kind.title).fontWeight(.medium)
                Text(row.kind.purpose)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(row.state.label)
                    .font(.system(size: 12))
                    .foregroundStyle(color)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                if row.state.needsAction {
                    Button("Open Settings…", action: open)
                        .controlSize(.small)
                }
            }
            .frame(width: 160, alignment: .trailing)
        }
    }

    private var color: Color {
        switch row.state {
        case .granted: .green
        case .missing, .asksEachTime, .denied, .needsRelaunch: .orange
        case .notNeeded, .unavailable, .asksOnFirstUse: .secondary
        }
    }
}
