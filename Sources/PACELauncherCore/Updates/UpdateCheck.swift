import Foundation

/// Decides what a check of GitHub Releases means. PACE tells the user
/// about a new version and installs it only when they ask.
public enum UpdateCheck {
    /// The GitHub repository releases are published in.
    public static let repository = "ahmadrio/pace-launcher"
    public static let latestReleaseAPI = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")!
    /// Automatic checks wait this long after the last answer.
    public static let interval: TimeInterval = 24 * 3600

    public enum Outcome: Equatable, Sendable {
        case available(GitHubRelease)
        case upToDate
        /// GitHub has no published release (404).
        case noRelease
        case failed(String)
    }

    /// What GitHub's answer means for a Mac running `current`. Drafts and
    /// pre-releases never count as new.
    public static func outcome(current: AppVersion, status: Int, body: Data) -> Outcome {
        switch status {
        case 200:
            guard let release = GitHubRelease.decode(body) else {
                // A release tagged with something that is not a version is
                // ignored, not retried every hour.
                return GitHubRelease.isRelease(body) ? .upToDate : .failed("GitHub sent an answer PACE can’t read.")
            }
            let isNew = release.version > current && !release.isDraft && !release.isPrerelease
            return isNew ? .available(release) : .upToDate
        case 404:
            return .noRelease
        case 403, 429:
            return .failed("GitHub is limiting requests. Try again later.")
        default:
            return .failed("GitHub answered with status \(status).")
        }
    }

    /// Whether an automatic check may ask GitHub at all: the user allows it,
    /// their settings are loaded (not an iCloud placeholder standing in with
    /// defaults), nothing pauses it, and test data folders point at a
    /// local server.
    public static func mayCheckAutomatically(
        enabled: Bool, settingsLoaded: Bool, paused: Bool, usingTestFolders: Bool, hasOverride: Bool
    ) -> Bool {
        enabled && settingsLoaded && !paused && (hasOverride || !usingTestFolders)
    }

    /// A day after the last answer; also when that answer seems to come
    /// from the future (the Mac's clock was set back).
    public static func isDue(lastSuccess: Date?, now: Date) -> Bool {
        guard let lastSuccess else { return true }
        if lastSuccess.timeIntervalSince(now) > 60 { return true }
        return now.timeIntervalSince(lastSuccess) >= interval
    }

    /// The release page, built from the repository and the parsed tag, never
    /// from a URL in GitHub's answer.
    public static func releasePage(for release: GitHubRelease) -> URL {
        let tag = release.tag.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? release.version.description
        return URL(string: "https://github.com/\(repository)/releases/tag/\(tag)")!
    }

    /// The DMG attached to a release, named by scripts/package-release.sh.
    /// Built like `releasePage`, never from a URL in GitHub's answer.
    public static func downloadURL(for release: GitHubRelease) -> URL {
        let tag = release.tag.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? release.version.description
        return URL(string: "https://github.com/\(repository)/releases/download/\(tag)/PACE-Launcher-\(release.version).dmg")!
    }

    /// Whether a downloaded app may replace this one: exactly the version
    /// that was offered, and newer. An old release is signed just as well,
    /// but must not come back.
    public static func mayInstall(version: String?, offered: GitHubRelease, current: AppVersion) -> Bool {
        guard let version = version.flatMap(AppVersion.init) else { return false }
        return version == offered.version && version > current
    }

    /// Whether this Mac can open an update with that LSMinimumSystemVersion.
    /// Once swapped in, one that can't would leave the user without PACE.
    public static func canRun(minimumSystem: String?, on system: OperatingSystemVersion) -> Bool {
        guard let needed = minimumSystem.flatMap(AppVersion.init) else { return false }
        return (needed.major, needed.minor, needed.patch) <= (system.majorVersion, system.minorVersion, system.patchVersion)
    }

    /// Whether PACE can swap its own bundle: a real .app the user may write
    /// to, not the hidden read-only copy macOS runs some downloads from.
    public static func canReplaceApp(atPath path: String, isWritable: Bool) -> Bool {
        path.hasSuffix(".app") && isWritable && !path.contains("/AppTranslocation/")
    }

    /// True the first time a version is found; `announced` is the last
    /// version the user was told about.
    public static func shouldAnnounce(_ release: GitHubRelease, announced: String?) -> Bool {
        release.version.description != announced
    }

    /// Whether macOS lets PACE post notifications.
    public enum NotificationPermission: Sendable {
        case allowed, denied, notAsked
    }

    /// How to tell the user about a new version found by itself.
    public struct Announcement: Equatable, Sendable {
        /// Post a macOS notification.
        public let notify: Bool
        /// Show PACE's own short message.
        public let showMessage: Bool
        /// Ask for permission, and notify once it is given.
        public let askPermission: Bool
    }

    /// A new version is always announced: the message covers every case
    /// without a notification. It does not wait for the permission prompt,
    /// which can stay unanswered.
    public static func announcement(for permission: NotificationPermission) -> Announcement {
        switch permission {
        case .allowed: Announcement(notify: true, showMessage: false, askPermission: false)
        case .denied: Announcement(notify: false, showMessage: true, askPermission: false)
        case .notAsked: Announcement(notify: false, showMessage: true, askPermission: true)
        }
    }
}
