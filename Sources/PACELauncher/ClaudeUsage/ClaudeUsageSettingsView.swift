import AppKit
import PACELauncherCore
import SwiftUI

/// Settings › Claude Usage: the switch, what the notch shows, and how to
/// connect Claude Code.
struct ClaudeUsageSettingsView: View {
    let settings: SettingsStore
    let monitor: ClaudeUsageMonitor

    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle(isOn: $settings.data.claudeUsage.isOn) {
                Text("Show Claude usage in the notch")
                Text("Shows how much of your Claude plan’s session (5 hours) and week is used. Point at the notch for details. On a screen without a notch it sits in the middle of the menu bar.")
            }
            .accessibilityIdentifier("claude-usage-on")
            if settings.data.claudeUsage.isOn {
                Picker("Show", selection: $settings.data.claudeUsage.style) {
                    ForEach(ClaudeUsageSettings.Style.allCases, id: \.self) { style in
                        Text(style.title).tag(style)
                    }
                }
            }
        }

        if settings.data.claudeUsage.isOn {
            Section {
                if let usage = monitor.usage {
                    Label("Connected. Last report \(usage.savedAt.formatted(date: .abbreviated, time: .shortened)).", systemImage: "checkmark.circle")
                } else {
                    Label("Waiting for the first report", systemImage: "hourglass")
                        .foregroundStyle(.secondary)
                }
                Text("1. Copy the setting and add it to ~/.claude/settings.json, inside the outer braces.\n2. Use Claude Code in a terminal. The numbers appear after Claude’s next answer.")
                    .fixedSize(horizontal: false, vertical: true)
                Text(setting)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    Spacer()
                    Button("Copy Setting") { TextPaster.copy(setting) }
                        .accessibilityIdentifier("copy-claude-setting")
                }
            } header: {
                Text("Connect Claude Code")
            } footer: {
                Text("Needs a Claude subscription. Claude Code reports the limits only while you use it in a terminal, so use on claude.ai shows up after its next answer. If you already have a status line, let your script pass its input on to this one instead.")
                    .sectionFooter()
            }
        }
    }

    private var setting: String {
        ClaudeStatusLine.setting(scriptPath: ClaudeUsageMonitor.scriptURL.path)
    }
}
