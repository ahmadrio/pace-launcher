import PACELauncherCore
import Observation
import SwiftUI

enum SettingsSection: String, CaseIterable, Identifiable {
    case general, appearance, shortcuts, snippets, quicklinks, scripts, claudeUsage, sync

    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .appearance: "Appearance"
        case .shortcuts: "Shortcuts"
        case .snippets: "Snippets"
        case .quicklinks: "Quicklinks"
        case .scripts: "Scripts"
        case .claudeUsage: "Claude Usage"
        case .sync: "Sync"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .appearance: "paintpalette"
        case .shortcuts: "keyboard"
        case .snippets: "text.quote"
        case .quicklinks: "link"
        case .scripts: "terminal"
        case .claudeUsage: "gauge.with.dots.needle.33percent"
        case .sync: "icloud"
        }
    }
}

/// Window state (no `@State`: its macro plugin is not in the CLT).
@Observable
final class SettingsWindowModel {
    var section = SettingsSection.general
}

struct SettingsView: View {
    let model: SettingsWindowModel
    let settings: SettingsStore
    let scripts: ScriptLibrary
    let autoExpand: AutoExpandController
    let sync: SyncController
    let shortcuts: ShortcutRecorder
    let clipboard: ClipboardMaintenance
    let quicklinks: QuicklinkEditor
    let updates: UpdateChecker
    let notifier: UpdateNotifier
    let claudeUsage: ClaudeUsageMonitor

    var body: some View {
        NavigationSplitView {
            List(selection: Binding(
                get: { model.section },
                // A click below the last row clears the selection: stay put.
                set: { if let section = $0 { model.section = section } }
            )) {
                ForEach(SettingsSection.allCases) { section in
                    Label(section.title, systemImage: section.symbol).tag(section)
                }
            }
            .toolbar(removing: .sidebarToggle)
            .safeAreaInset(edge: .bottom) {
                if AppPaths.isUsingTestFolders {
                    Label("Test data folders in use", systemImage: "exclamationmark.triangle")
                        .font(.system(size: 11))
                        .foregroundStyle(.orange)
                        .padding(12)
                }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 200, max: 260)
        } detail: {
            Form { detail }
                .formStyle(.grouped)
                // Each section starts at its top.
                .id(model.section)
                .navigationTitle(model.section.title)
        }
        .frame(minWidth: 680, minHeight: 460)
        // Leaving Shortcuts ends a pending recording.
        .onChange(of: model.section) { shortcuts.stop() }
    }

    @ViewBuilder private var detail: some View {
        switch model.section {
        case .general:
            GeneralSettings(settings: settings, clipboard: clipboard, updates: updates, notifier: notifier)
        case .appearance:
            AppearanceSettings(settings: settings)
        case .shortcuts:
            ShortcutsSettings(recorder: shortcuts, scripts: scripts)
        case .scripts:
            ScriptsSettings(scripts: scripts)
        case .snippets:
            SnippetSettings(settings: settings, autoExpand: autoExpand)
        case .quicklinks:
            QuicklinksSettings(settings: settings, editor: quicklinks)
        case .claudeUsage:
            ClaudeUsageSettingsView(settings: settings, monitor: claudeUsage)
        case .sync:
            SyncSettings(sync: sync, settings: settings)
        }
    }
}

private struct GeneralSettings: View {
    let settings: SettingsStore
    let clipboard: ClipboardMaintenance
    let updates: UpdateChecker
    let notifier: UpdateNotifier

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.data.showMenuBarIcon) {
                Text("Show menu bar icon")
                Text("When hidden, use the launcher commands “Toggle Menu Bar Icon”, “Settings” and “Quit PACE Launcher”.")
            }
            if LoginItem.isInstalled {
                Toggle("Launch at login", isOn: Binding(
                    get: { LoginItem.isEnabled },
                    set: { LoginItem.setEnabled($0) }
                ))
            }
            LabeledContent("Accessibility") {
                Text(AccessibilityPermission.isGranted ? "Granted" : "Not granted")
                    .foregroundStyle(AccessibilityPermission.isGranted ? .green : .orange)
                if !AccessibilityPermission.isGranted {
                    Button("Open Settings…") {
                        AccessibilityPermission.prompt()
                        AccessibilityPermission.openSettings()
                    }
                }
            }
        }

        UpdateSettings(settings: settings, updates: updates, notifier: notifier)

        Section("Clipboard History") {
            Picker(selection: Binding(
                get: { settings.data.clipboardRetention },
                set: { clipboard.choose($0) }
            )) {
                ForEach(ClipboardRetention.allCases, id: \.self) { retention in
                    Text(retention.title).tag(retention)
                }
            } label: {
                Text("Keep history")
                Text("Older clips are removed every hour. Pinned clips are always kept.")
            }
            .alert(
                clipboard.pendingRetention.map { $0.count == 1 ? "Delete 1 clip?" : "Delete \($0.count) clips?" } ?? "",
                isPresented: Binding(
                    get: { clipboard.pendingRetention != nil },
                    set: { if !$0 { clipboard.cancelRetention() } }
                ),
                presenting: clipboard.pendingRetention
            ) { pending in
                Button("Delete", role: .destructive) { clipboard.confirmRetention(pending) }
                Button("Cancel", role: .cancel) { clipboard.cancelRetention() }
            } message: { pending in
                Text("Unpinned clips not used within \(pending.retention.title) are deleted now.")
            }
            HStack {
                if let status = clipboard.status {
                    Text(status).foregroundStyle(.secondary)
                }
                Spacer()
                Button("Clear History…") { clipboard.pressClear() }
                    .accessibilityIdentifier("clear-clipboard-history")
            }
        }

        Section("Emoji") {
            Picker(selection: $settings.data.emojiSkinTone) {
                ForEach(EmojiSkinTone.allCases, id: \.self) { tone in
                    Text(tone.title + (tone.modifier.map { " \($0)" } ?? "")).tag(tone)
                }
            } label: {
                Text("Skin tone")
                Text("Used for hand and person emoji. In the emoji picker, ⌘T switches it, and ⌘⇧T gives one emoji its own.")
            }
            .accessibilityIdentifier("emoji-skin-tone")
            let own = settings.data.ownSkinToneCount
            if own > 0 {
                LabeledContent(own == 1 ? "1 emoji has its own skin tone" : "\(own) emoji have their own skin tone") {
                    Button("Reset") { settings.data.emojiSkinTones = [:] }
                        .accessibilityIdentifier("reset-emoji-tones")
                }
            }
        }
    }
}

/// Automatic update checks, the current version, and "Check Now".
private struct UpdateSettings: View {
    let settings: SettingsStore
    let updates: UpdateChecker
    let notifier: UpdateNotifier

    var body: some View {
        @Bindable var settings = settings
        Section("Updates") {
            if let release = updates.available {
                LabeledContent {
                    if updates.installer.isInstalling {
                        ProgressView().controlSize(.small)
                    }
                    Button(updates.installer.canInstall ? "Install" : "Download…") { updates.installAvailable() }
                        .buttonStyle(.borderedProminent)
                        .disabled(updates.installer.isInstalling)
                        .accessibilityIdentifier("install-update")
                } label: {
                    Label("PACE Launcher \(release.version.description) is available", systemImage: "arrow.down.circle")
                }
            }
            Toggle(isOn: $settings.data.checkForUpdates) {
                Text("Check for updates automatically")
                Text(UpdateChecker.explanation)
            }
            .accessibilityIdentifier("check-updates-automatically")
            LabeledContent(statusLine) {
                if updates.isChecking {
                    ProgressView().controlSize(.small)
                }
                Button("Check Now") { updates.checkNow() }
                    .disabled(updates.isChecking)
                    .accessibilityIdentifier("check-updates-now")
            }
            notificationRow
        }
    }

    /// Whether a new version arrives as a notification, and the way to
    /// change that. Read again whenever PACE becomes active, for a switch
    /// flipped in System Settings.
    private var notificationRow: some View {
        LabeledContent(notificationLine) {
            switch notifier.permission {
            case .notAsked?:
                Button("Allow Notifications…") { Task { await notifier.requestPermission() } }
                    .accessibilityIdentifier("allow-update-notifications")
            case .denied?:
                Button("Open Settings…") { notifier.openSystemSettings() }
                    .accessibilityIdentifier("open-notification-settings")
            case .allowed?, nil:
                EmptyView()
            }
        }
        .task { await notifier.refreshPermission() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await notifier.refreshPermission() }
        }
    }

    private var notificationLine: String {
        switch notifier.permission {
        case .allowed?: "New versions appear as a notification"
        case .denied?: "Notifications are off; new versions show a short message"
        case .notAsked?, nil: "New versions show a short message"
        }
    }

    private var statusLine: String {
        let version = updates.current.map { "Version \($0)" } ?? "Version unknown"
        guard let checked = updates.lastSuccess else { return "\(version) · Not checked yet" }
        return "\(version) · Last checked \(checked.formatted(date: .abbreviated, time: .shortened))"
    }
}

private struct AppearanceSettings: View {
    let settings: SettingsStore

    private var theme: ThemeSettings { settings.data.theme }

    var body: some View {
        Section {
            Picker("Theme", selection: Binding(
                get: { theme.preset },
                set: { settings.data.theme.apply($0) }
            )) {
                ForEach(ThemePreset.allCases.filter { $0 != .custom }, id: \.self) { preset in
                    Text(preset.title).tag(preset)
                }
                if theme.preset == .custom {
                    Text(ThemePreset.custom.title).tag(ThemePreset.custom)
                }
            }
            Picker("Mode", selection: Binding(
                get: { theme.appearance },
                set: { settings.data.theme.setAppearance($0) }
            )) {
                Text("System").tag(AppearanceMode.system)
                Text("Light").tag(AppearanceMode.light)
                Text("Dark").tag(AppearanceMode.dark)
            }
            .pickerStyle(.segmented)
        }

        Section {
            LabeledContent("Accent color") {
                if theme.accent != nil {
                    Button("Use system accent") { settings.data.theme.setAccent(nil) }
                }
                ColorPicker("Accent color", selection: Binding(
                    get: { theme.accent.map { Color(red: $0.red, green: $0.green, blue: $0.blue) } ?? .accentColor },
                    set: { settings.data.theme.setAccent(RGB($0)) }
                ), supportsOpacity: false)
                .labelsHidden()
            }
            Slider(value: Binding(
                get: { theme.glassTint },
                set: { settings.data.theme.setGlassTint($0) }
            ), in: 0...0.9) {
                Text("Glass density: \(Int((theme.glassTint * 100).rounded()))%")
                Text("Lower lets more of the desktop show through the launcher.")
            }
        }
    }
}

private struct ScriptsSettings: View {
    let scripts: ScriptLibrary

    var body: some View {
        // Reading foldersVersion makes the list refresh after Add/Remove.
        let _ = scripts.foldersVersion
        Section {
            folderRow(AppPaths.scriptsDirectory, note: "Main folder (follows iCloud sync)", removable: false)
            ForEach(scripts.extraFolders, id: \.path) { folder in
                folderRow(folder, note: "This Mac only", removable: true)
            }
            HStack {
                Spacer()
                Button("Reload") { scripts.reload() }
                Button("Open Main Folder") { scripts.openFolder() }
                Button("Add Folder…", action: addFolder)
            }
        } header: {
            Text("Folders")
        } footer: {
            Text("PACE runs any script whose header has a title (`# @pace.title` or `# @raycast.title`). Found \(scripts.scripts.count) script command(s).")
                .sectionFooter()
        }
    }

    private func folderRow(_ folder: URL, note: String, removable: Bool) -> some View {
        LabeledContent {
            Button("Show") { NSWorkspace.shared.open(folder) }
            if removable {
                Button("Remove") {
                    scripts.setExtraFolders(scripts.extraFolders.filter { $0 != folder })
                }
            }
        } label: {
            Label {
                Text((folder.path as NSString).abbreviatingWithTildeInPath).lineLimit(1).truncationMode(.middle)
                Text(note)
            } icon: {
                Image(systemName: "folder")
            }
        }
    }

    private func addFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Add Folder"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        scripts.setExtraFolders(scripts.extraFolders + [url])
    }
}

private struct SnippetSettings: View {
    let settings: SettingsStore
    let autoExpand: AutoExpandController

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.data.autoExpandEnabled) {
                Text("Expand snippet keywords as I type, in any app")
                Text("Type a snippet’s keyword (like ;addr) and it is replaced right away. Never in password fields or in PACE itself.")
            }
            LabeledContent("Input Monitoring") {
                if KeystrokeMonitor.hasPermission {
                    Text("Granted").foregroundStyle(.green)
                } else {
                    Text("Needed").foregroundStyle(.orange)
                    Button("Grant…") {
                        KeystrokeMonitor.requestPermission()
                        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
            }
        }

        Section("Don’t expand in these apps") {
            ForEach(settings.data.autoExpandExcludedBundleIDs, id: \.self) { bundleID in
                LabeledContent(Self.name(of: bundleID)) {
                    Button("Remove") {
                        settings.data.autoExpandExcludedBundleIDs.removeAll { $0 == bundleID }
                    }
                }
            }
            HStack {
                Spacer()
                Menu("Add App") {
                    ForEach(Self.runningApps(excluding: settings.data.autoExpandExcludedBundleIDs), id: \.bundleID) { app in
                        Button(app.name) { settings.data.autoExpandExcludedBundleIDs.append(app.bundleID) }
                    }
                }
                .fixedSize()
            }
        }
    }

    private static func name(of bundleID: String) -> String {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)?.deletingPathExtension().lastPathComponent ?? bundleID
    }

    private static func runningApps(excluding: [String]) -> [(name: String, bundleID: String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in
                guard let id = app.bundleIdentifier, !excluding.contains(id), id != Bundle.main.bundleIdentifier else { return nil }
                return (app.localizedName ?? id, id)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

private struct SyncSettings: View {
    let sync: SyncController
    let settings: SettingsStore

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: Binding(
                get: { sync.isEnabled },
                set: { on in Task { try? await sync.setEnabled(on) } }
            )) {
                Text("Store data in iCloud Drive")
                Text(sync.isEnabled
                    ? "Snippets, notes, script commands and settings live in iCloud Drive › PACE Launcher, so they survive a reset and open in the Files app. The clipboard and usage databases always stay on this Mac."
                    : "Everything stays on this Mac. While this is off, PACE doesn’t read or write iCloud Drive.")
            }
            .disabled(sync.isBusy)

            if sync.isBusy {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Working…").foregroundStyle(.secondary)
                }
            }
            if let status = sync.status {
                Text(status)
                    .foregroundStyle(sync.statusIsError ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                    .textSelection(.enabled)
            }
        }

        Section {
            Toggle(isOn: $settings.data.includeClipboardInBackup) {
                Text("Include clipboard history in backup")
                Text("Clipboard history can contain sensitive data. Files in iCloud Drive are encrypted by Apple, but end-to-end only when Advanced Data Protection is on.")
            }
            .disabled(!sync.isEnabled)

            if sync.isEnabled {
                if let choice = sync.pendingRestoreChoice {
                    restoreChoice(choice)
                }
                LabeledContent(sync.lastBackup.map { "Last backup: \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "No backup yet.") {
                    Button("Back Up Now") { Task { await sync.backupNow() } }
                        .disabled(!settings.data.includeClipboardInBackup || sync.pendingRestoreChoice != nil || sync.isBusy)
                }
            }
        } header: {
            Text("Clipboard history backup")
        } footer: {
            if !sync.isEnabled {
                Text("Clipboard backups already in iCloud Drive are kept while sync is off.")
                    .sectionFooter()
            }
        }

        if sync.isEnabled, !sync.backups.isEmpty {
            Section("Restore clipboard history") {
                ForEach(sync.backups) { backup in
                    backupRow(backup)
                }
            }
        }

        Section {
            HStack {
                Spacer()
                Button(sync.armedAction == "delete" ? "Press Again to Delete All iCloud Backups" : "Delete iCloud Backups…") {
                    if sync.confirm("delete") { sync.deleteBackups() }
                }
                .disabled(sync.isBusy)
            }
        }
    }

    private func restoreChoice(_ choice: SyncController.RestoreChoice) -> some View {
        let date = choice.backup.date.formatted(date: .abbreviated, time: .shortened)
        let clips = choice.clips.map { "\($0) clips" } ?? "downloading…"
        let restoreKey = "choice-restore"
        return VStack(alignment: .leading, spacing: 8) {
            Label("Found a clipboard backup from an earlier install: \(date), \(clips). Automatic backups are paused until you choose.", systemImage: "clock.arrow.circlepath")
            HStack {
                Button(sync.armedAction == restoreKey ? "Press Again to Restore" : "Restore from Backup") {
                    if sync.confirm(restoreKey) { Task { await sync.restore(choice.backup) } }
                }
                Button("Keep Current History") { Task { await sync.keepCurrentHistory() } }
            }
            .disabled(sync.isBusy)
        }
    }

    private func backupRow(_ backup: SyncController.Backup) -> some View {
        let key = "restore-" + backup.url.lastPathComponent
        return LabeledContent {
            Button(sync.armedAction == key ? "Press Again to Restore" : "Restore…") {
                if sync.confirm(key) { Task { await sync.restore(backup) } }
            }
            .disabled(sync.isBusy)
        } label: {
            Label {
                Text(backup.date.formatted(date: .abbreviated, time: .shortened))
                if !backup.isDownloaded { Text("in iCloud") }
            } icon: {
                Image(systemName: backup.isDownloaded ? "doc" : "icloud")
            }
        }
    }
}

extension View {
    /// Text under a settings section, starting where the rows do.
    func sectionFooter() -> some View {
        font(.system(size: 11))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .multilineTextAlignment(.leading)
    }
}
