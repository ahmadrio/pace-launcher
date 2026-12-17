import AppKit
import PACELauncherCore

/// Remembers when each app was last brought to the front (since PACE
/// started), and lists the apps running now. Kept in memory only, for
/// the life of the app.
final class AppActivationTracker {
    private(set) var lastActive: [String: Date] = [:]
    private var observer: NSObjectProtocol?

    init() {
        if let front = NSWorkspace.shared.frontmostApplication, let info = Self.info(for: front) {
            lastActive[info.key] = .now
        }
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let info = Self.info(for: app) else { return }
            self?.lastActive[info.key] = .now
        }
    }

    /// Apps with a Dock icon, without PACE itself.
    func runningApps() -> [RunningAppInfo] {
        let own = ProcessInfo.processInfo.processIdentifier
        return NSWorkspace.shared.runningApplications.compactMap { app in
            guard app.activationPolicy == .regular, app.processIdentifier != own, !app.isTerminated else { return nil }
            return Self.info(for: app)
        }
    }

    private static func info(for app: NSRunningApplication) -> RunningAppInfo? {
        guard let url = app.bundleURL else { return nil }
        let name = app.localizedName ?? url.deletingPathExtension().lastPathComponent
        return RunningAppInfo(bundleID: app.bundleIdentifier, name: name, path: url.path)
    }
}
