import Foundation
import Observation
import PACELauncherCore

/// Follows the plan limits that Claude Code's status line saves
/// (`ClaudeStatusLine`). Reads one small file; no network, no other app.
@Observable
final class ClaudeUsageMonitor {
    /// The limits right now; nil until Claude Code reported once.
    private(set) var usage: ClaudeUsage?

    @ObservationIgnored var onAlert: (ClaudeUsageAlert) -> Void = { _ in }
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var lastChange: Date?

    static var scriptURL: URL { AppPaths.localRoot.appending(path: ClaudeStatusLine.scriptName) }
    private static var usageURL: URL { AppPaths.localRoot.appending(path: ClaudeStatusLine.usageName) }

    func start() {
        guard loop == nil else { return }
        installScript()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                self?.update()
                try? await Task.sleep(for: .seconds(5), tolerance: .seconds(2))
            }
        }
    }

    func stop() {
        loop?.cancel()
        loop = nil
        lastChange = nil
        usage = nil
    }

    private func update(now: Date = .now) {
        var latest = usage
        let changed = try? FileManager.default.attributesOfItem(atPath: Self.usageURL.path)[.modificationDate] as? Date
        if let changed, changed != lastChange {
            lastChange = changed
            if let data = try? Data(contentsOf: Self.usageURL), let saved = ClaudeUsage.decode(data) {
                latest = usage?.merging(saved) ?? saved
            }
        }
        let current = latest?.current(at: now)
        guard current != usage else { return }
        let previous = usage
        usage = current
        if let previous, let current, let alert = ClaudeUsageAlert.between(previous, current) {
            onAlert(alert)
        }
    }

    private func installScript() {
        let data = Data(ClaudeStatusLine.script.utf8)
        let url = Self.scriptURL
        do {
            if (try? Data(contentsOf: url)) != data {
                try data.write(to: url, options: .atomic)
            }
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        } catch {
            Log.app.error("could not write the Claude status line script: \(error.localizedDescription, privacy: .public)")
        }
    }
}
