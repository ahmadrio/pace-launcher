import Foundation
import PACELauncherCore
import Security

/// Turns a downloaded DMG into a checked copy of the new app, ready to take
/// this app's place. Runs off the main actor.
///
/// A file PACE downloads itself is not quarantined, so Gatekeeper never looks
/// at it: the checks here are what keeps anything but a real PACE release out.
nonisolated enum UpdatePackage {
    struct Problem: LocalizedError {
        let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }

    /// Copies the app out of `dmg` next to `app` (same volume, so the swap is
    /// a rename) and returns the copy once it has passed every check.
    @concurrent
    static func stage(dmg: URL, replacing app: URL, offered: GitHubRelease, current: AppVersion) async throws -> URL {
        let files = FileManager.default
        let mount = files.temporaryDirectory.appending(path: "pace-update-\(UUID().uuidString)")
        try files.createDirectory(at: mount, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: mount) }
        guard run("/usr/sbin/diskutil", ["image", "attach", "--readOnly", "--nobrowse", "--mountPoint", mount.path, dmg.path]) else {
            throw Problem("The download could not be opened. It may be incomplete.")
        }
        // Runs before the folder above is removed.
        defer { _ = run("/usr/sbin/diskutil", ["eject", mount.path]) }

        let folder = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        let copy = folder.appending(path: app.lastPathComponent)
        do {
            try files.copyItem(at: mount.appending(path: "PACE Launcher.app"), to: copy)
            // The copy is checked, not the DMG: it is what gets installed.
            try await check(copy, offered: offered, current: current)
        } catch {
            try? files.removeItem(at: folder)
            throw error
        }
        return copy
    }

    /// Throws unless `app` is a PACE release that may replace this one. Run
    /// again right before the swap when the copy had to wait.
    @concurrent
    static func check(_ app: URL, offered: GitHubRelease, current: AppVersion) async throws {
        // A symlink could point at some other, validly signed copy.
        let values = try app.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        guard values.isDirectory == true, values.isSymbolicLink != true else {
            throw Problem("The download does not contain PACE Launcher.")
        }
        guard let requirement = ownRequirement() else {
            throw Problem("This copy of PACE Launcher is not signed, so an update can’t be checked against it.")
        }
        var code: SecStaticCode?
        let flags = SecCSFlags(rawValue: kSecCSStrictValidate | kSecCSCheckAllArchitectures | kSecCSCheckNestedCode)
        guard SecStaticCodeCreateWithPath(app as CFURL, [], &code) == errSecSuccess, let code,
              SecStaticCodeCheckValidity(code, flags, requirement) == errSecSuccess
        else {
            throw Problem("The download is not signed by the maker of this copy of PACE Launcher, so it was not installed.")
        }
        // Read after the signature check, which covers Info.plist.
        let info = try PropertyListSerialization.propertyList(
            from: Data(contentsOf: app.appending(path: "Contents/Info.plist")), format: nil
        ) as? [String: Any]
        guard UpdateCheck.mayInstall(version: info?["CFBundleShortVersionString"] as? String, offered: offered, current: current) else {
            throw Problem("The download is not version \(offered.version).")
        }
        let minimum = info?["LSMinimumSystemVersion"] as? String
        guard UpdateCheck.canRun(minimumSystem: minimum, on: ProcessInfo.processInfo.operatingSystemVersion) else {
            throw Problem("Version \(offered.version) needs \(minimum.map { "macOS \($0)" } ?? "a newer macOS"). Update macOS first.")
        }
    }

    /// What identifies PACE: its bundle id and signing certificate. The same
    /// rule macOS uses to keep privacy permissions across versions.
    private static func ownRequirement() -> SecRequirement? {
        var code: SecCode?
        var file: SecStaticCode?
        var requirement: SecRequirement?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecCodeCopyStaticCode(code, [], &file) == errSecSuccess, let file,
              SecCodeCopyDesignatedRequirement(file, [], &requirement) == errSecSuccess
        else { return nil }
        return requirement
    }

    /// False when the tool fails or takes longer than two minutes.
    private static func run(_ tool: String, _ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let ended = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in ended.signal() }
        do { try process.run() } catch { return false }
        guard ended.wait(timeout: .now() + 120) == .success else {
            process.terminate()
            return false
        }
        return process.terminationStatus == 0
    }
}
