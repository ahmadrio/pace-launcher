import AppKit
import Observation
import PACELauncherCore
import UserNotifications

/// Announces a new PACE version in Notification Center, where it stays until
/// the user opens or clears it. Everything happens on this Mac; a click only
/// reports back, so what it opens is decided by `UpdateChecker`.
@Observable
final class UpdateNotifier: NSObject {
    /// Nil until macOS has been asked once.
    private(set) var permission: UpdateCheck.NotificationPermission?

    /// The notification or its button was clicked.
    @ObservationIgnored var onOpen: () -> Void = {}

    /// When a notification was last clicked.
    @ObservationIgnored private var lastClick = Date.distantPast
    /// macOS also reopens PACE for a click, a moment after reporting it; that
    /// reopen must not bring up the launcher.
    var wasJustClicked: Bool { abs(lastClick.timeIntervalSinceNow) < 1 }

    /// One identifier, so a newer version replaces the older announcement.
    private static let requestID = "update"
    private static let categoryID = "update"
    private static let installActionID = "install"
    /// Whether a click installs the update or opens its page.
    @ObservationIgnored private var canInstall = false

    @ObservationIgnored private let center = UNUserNotificationCenter.current()
    /// The release being announced; nil once it is no longer news. The
    /// permission prompt can be answered long after the update was found.
    @ObservationIgnored private var announcing: GitHubRelease?

    /// Call before the app finishes launching: a click on a notification can
    /// be what starts PACE, and macOS reports it only to an existing delegate.
    func start(canInstall: Bool) {
        self.canInstall = canInstall
        center.delegate = self
        let install = UNNotificationAction(identifier: Self.installActionID, title: canInstall ? "Install" : "Download", options: .foreground)
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.categoryID, actions: [install], intentIdentifiers: []),
        ])
        Task { await refreshPermission() }
    }

    /// Posts a notification, or runs `showMessage` when macOS does not let
    /// PACE post one (or has not been told yet).
    func announce(_ release: GitHubRelease, current: AppVersion?, showMessage: @escaping () -> Void) {
        announcing = release
        Task {
            let plan = UpdateCheck.announcement(for: await refreshPermission())
            if plan.showMessage { showMessage() }
            if plan.askPermission {
                guard await requestPermission(), announcing == release else { return }
            } else if !plan.notify {
                return
            }
            let posted = await post(release, current: current)
            if !posted, !plan.showMessage { showMessage() }
        }
    }

    /// Takes the announcement back: this PACE is the newest version.
    func clear() {
        announcing = nil
        center.removeDeliveredNotifications(withIdentifiers: [Self.requestID])
    }

    /// Shows the macOS prompt the first time; later calls only return the
    /// user's answer.
    @discardableResult
    func requestPermission() async -> Bool {
        var granted = false
        do {
            granted = try await center.requestAuthorization(options: [.alert])
        } catch {
            Log.app.error("notification permission request failed: \(error.localizedDescription, privacy: .public)")
        }
        await refreshPermission()
        return granted
    }

    @discardableResult
    func refreshPermission() async -> UpdateCheck.NotificationPermission {
        // macOS already answers "denied" while its prompt is on screen.
        let settings = await center.notificationSettings()
        // Allowed, but with nowhere to show up, is the same as not allowed.
        let isVisible = settings.alertSetting == .enabled || settings.notificationCenterSetting == .enabled
        let fresh: UpdateCheck.NotificationPermission = switch settings.authorizationStatus {
        case .authorized, .provisional: isVisible ? .allowed : .denied
        case .notDetermined: .notAsked
        default: .denied
        }
        if fresh != permission { permission = fresh }
        return fresh
    }

    /// System Settings › Notifications › PACE Launcher.
    func openSystemSettings() {
        let id = Bundle.main.bundleIdentifier ?? ""
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)") {
            NSWorkspace.shared.open(url)
        }
    }

    private func post(_ release: GitHubRelease, current: AppVersion?) async -> Bool {
        let content = UNMutableNotificationContent()
        content.title = "PACE Launcher \(release.version) is available"
        content.body = (current.map { "You have \($0). " } ?? "") + (canInstall ? "Click to install it." : "Click to open the download page.")
        content.categoryIdentifier = Self.categoryID
        do {
            try await center.add(UNNotificationRequest(identifier: Self.requestID, content: content, trigger: nil))
            Log.app.notice("announced \(release.version.description, privacy: .public) in Notification Center")
            return true
        } catch {
            Log.app.error("could not post the update notification: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}

// macOS may call these on any queue.
extension UpdateNotifier: nonisolated UNUserNotificationCenterDelegate {
    /// Without this, nothing is shown while PACE is the active app.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard response.actionIdentifier != UNNotificationDismissActionIdentifier else { return }
        await MainActor.run {
            lastClick = .now
            onOpen()
        }
    }
}
