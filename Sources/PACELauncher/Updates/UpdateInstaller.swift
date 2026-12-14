import AppKit
import Observation
import PACELauncherCore

/// Installs a new version when the user asks for it: downloads the release's
/// DMG, checks it, swaps the app bundle and reopens PACE. Until the swap this
/// copy stays untouched, so a failure leaves a working PACE behind.
@Observable
final class UpdateInstaller {
    /// From the click until PACE quits or the update failed.
    private(set) var isInstalling = false

    /// Shows a short message for the given number of seconds, with a
    /// checkmark once something is done.
    @ObservationIgnored var showMessage: (_ text: String, _ duration: TimeInterval, _ isDone: Bool) -> Void = { _, _, _ in }
    /// Why PACE must not quit right now ("Close the snippet editor"), if so.
    @ObservationIgnored var reasonToWait: () -> String? = { nil }

    /// False when PACE runs from the DMG, a translocated copy or a folder
    /// this user can't write to; the release page is the way then.
    let canInstall: Bool = {
        let app = Bundle.main.bundleURL
        let files = FileManager.default
        return UpdateCheck.canReplaceApp(
            atPath: app.path,
            isWritable: files.isWritableFile(atPath: app.path) && files.isWritableFile(atPath: app.deletingLastPathComponent().path)
        )
    }()

    private static var installedKey: String {
        MachineDefaults.key("installedUpdateVersion", usingTestFolders: AppPaths.isUsingTestFolders)
    }

    func install(_ release: GitHubRelease, current: AppVersion) {
        guard canInstall, !isInstalling else { return }
        isInstalling = true
        Log.app.notice("installing \(release.version.description, privacy: .public)")
        Task {
            do {
                showMessage("Downloading PACE Launcher \(release.version)…", 600, false)
                let app = Bundle.main.bundleURL
                let copy = try await downloadAndCheck(release, replacing: app, current: current)
                // Its folder was made for this copy only (UpdatePackage.stage).
                defer { try? FileManager.default.removeItem(at: copy.deletingLastPathComponent()) }
                // The wait can take days, and macOS tidies temporary files:
                // check again, and start over if something opened meanwhile.
                while reasonToWait() != nil {
                    await waitUntilQuittingIsSafe(release)
                    try await UpdatePackage.check(copy, offered: release, current: current)
                }
                _ = try FileManager.default.replaceItemAt(app, withItemAt: copy)
                try reopen(app, version: release.version)
            } catch {
                isInstalling = false
                Log.app.error("update failed: \(error.localizedDescription, privacy: .public)")
                showMessage("PACE Launcher \(release.version) was not installed.", 2, false)
                UpdateAlert.showFailure(error.localizedDescription) {
                    NSWorkspace.shared.open(UpdateCheck.releasePage(for: release))
                }
            }
        }
    }

    /// Says so once, after an update has reopened PACE.
    func reportFinishedUpdate(current: AppVersion?) {
        let defaults = UserDefaults.standard
        guard let version = defaults.string(forKey: Self.installedKey) else { return }
        defaults.removeObject(forKey: Self.installedKey)
        guard version == current?.description else { return }
        showMessage("PACE Launcher was updated to \(version).", 4, true)
    }

    private func downloadAndCheck(_ release: GitHubRelease, replacing app: URL, current: AppVersion) async throws -> URL {
        let dmg = try await download(release)
        defer { try? FileManager.default.removeItem(at: dmg) }
        return try await UpdatePackage.stage(dmg: dmg, replacing: app, offered: release, current: current)
    }

    private func download(_ release: GitHubRelease) async throws -> URL {
        // Test hook, like PACEUpdatesURLOverride. The checks stay the same.
        let override = UserDefaults.standard.string(forKey: "PACEUpdateDownloadOverride").flatMap(URL.init(string:))
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.timeoutIntervalForResource = 600
        configuration.httpAdditionalHeaders = ["Accept-Language": "en", "User-Agent": "PACELauncher"]
        let session = URLSession(configuration: configuration)
        defer { session.finishTasksAndInvalidate() }
        let (file, response) = try await session.download(from: override ?? UpdateCheck.downloadURL(for: release))
        do {
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else { throw UpdatePackage.Problem("GitHub answered with status \(status).") }
            // diskutil goes by the file extension.
            let dmg = FileManager.default.temporaryDirectory.appending(path: "pace-update-\(UUID().uuidString).dmg")
            try FileManager.default.moveItem(at: file, to: dmg)
            return dmg
        } catch {
            try? FileManager.default.removeItem(at: file)
            throw error
        }
    }

    private func waitUntilQuittingIsSafe(_ release: GitHubRelease) async {
        var shown: String?
        while let reason = reasonToWait() {
            if reason != shown {
                shown = reason
                showMessage("PACE Launcher \(release.version) is ready. \(reason)", 8, false)
            }
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    /// Quits the normal way (notes and backups are saved) while a small
    /// helper waits to open the new version.
    private func reopen(_ app: URL, version: AppVersion) throws {
        UserDefaults.standard.set(version.description, forKey: Self.installedKey)
        Log.app.notice("installed \(version.description, privacy: .public); reopening")
        showMessage("Installed. Reopening PACE Launcher…", 30, true)
        let helper = Process()
        helper.executableURL = URL(filePath: "/bin/sh")
        // Paths are arguments, never part of the script.
        helper.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.1; done; exec /usr/bin/open \"$2\"", "sh", "\(getpid())", app.path]
        do {
            try helper.run()
        } catch {
            throw UpdatePackage.Problem("Version \(version) is installed. Quit and open PACE Launcher to start using it.")
        }
        // Not from this Task: while quitting waits for the last clipboard
        // backup, AppKit spins the run loop inside the current main queue job,
        // and the backup's own main actor work would never get its turn.
        RunLoop.main.perform {
            MainActor.assumeIsolated {
                NSApp.terminate(nil)
                // Only reached when macOS refused to quit.
                Log.app.error("macOS did not let PACE quit after an update")
                helper.terminate()
                self.isInstalling = false
                self.showMessage("PACE Launcher \(version) is installed. Quit and open PACE to start using it.", 8, true)
            }
        }
    }
}
