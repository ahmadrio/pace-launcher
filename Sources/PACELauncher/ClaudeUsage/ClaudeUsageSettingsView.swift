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
        VStack(alignment: .leading, spacing: 14) {
            Toggle("Show Claude usage in the notch", isOn: $settings.data.claudeUsage.isOn)
                .accessibilityIdentifier("claude-usage-on")
            note("Shows how much of your Claude plan’s session (5 hours) and week is used. Point at the notch for details. On a screen without a notch it sits in the middle of the menu bar.")

            if settings.data.claudeUsage.isOn {
                Picker("Show", selection: $settings.data.claudeUsage.style) {
                    ForEach(ClaudeUsageSettings.Style.allCases, id: \.self) { style in
                        Text(style.title).tag(style)
                    }
                }
                .frame(maxWidth: 320)

                Divider()

                Text("Connect Claude Code").font(.headline)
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
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.quaternary, in: .rect(cornerRadius: 6))
                Button("Copy Setting") { TextPaster.copy(setting) }
                    .accessibilityIdentifier("copy-claude-setting")
                note("Needs a Claude subscription. Claude Code reports the limits only while you use it in a terminal, so use on claude.ai shows up after its next answer. If you already have a status line, let your script pass its input on to this one instead.")
            }
        }
    }

    private var setting: String {
        ClaudeStatusLine.setting(scriptPath: ClaudeUsageMonitor.scriptURL.path)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
