import Foundation
import Testing
@testable import PACELauncherCore

private func version(_ text: String) throws -> AppVersion {
    try #require(AppVersion(text))
}

private func release(_ tag: String, draft: Bool = false, prerelease: Bool = false) throws -> GitHubRelease {
    try #require(GitHubRelease.decode(body(tag, draft: draft, prerelease: prerelease)))
}

private func body(_ tag: String, draft: Bool = false, prerelease: Bool = false) -> Data {
    Data(#"{"tag_name":"\#(tag)","draft":\#(draft),"prerelease":\#(prerelease),"html_url":"https://evil.example/x"}"#.utf8)
}

struct UpdateCheckTests {
    @Test func `reads versions`() throws {
        #expect(try version("1.2.3").description == "1.2.3")
        #expect(try version("v1.2.3").description == "1.2.3")
        #expect(try version("V1.2").description == "1.2.0")
        #expect(try version("2").description == "2.0.0")
        #expect(try version("v1.2").description == "1.2.0")
        for bad in ["", "v", "1.2.3.4", "1.2.3-beta", "1..2", " 1.2", "+1", "1.-2", "v1.2.3/../x", "1.2.", ".1", "1.٣"] {
            #expect(AppVersion(bad) == nil, "\(bad)")
        }
    }

    @Test func `compares versions`() throws {
        #expect(try version("1.0.0") < version("1.0.1"))
        #expect(try version("1.0.1") < version("1.1.0"))
        #expect(try version("1.1.0") < version("2.0.0"))
        #expect(try version("1.10.0") > version("1.9.0"))
        #expect(try version("1.0") == version("1.0.0"))
    }

    @Test func `decodes a release`() throws {
        let found = try release("v1.1.0")
        #expect(found.tag == "v1.1.0")
        #expect(found.version == (try version("1.1.0")))
        #expect(!found.isDraft)
        #expect(!found.isPrerelease)

        let bare = try #require(GitHubRelease.decode(Data(#"{"tag_name":"v2.0.0"}"#.utf8)))
        #expect(!bare.isDraft && !bare.isPrerelease)

        #expect(GitHubRelease.decode(body("nightly")) == nil)
        #expect(GitHubRelease.decode(Data("nonsense".utf8)) == nil)
        #expect(GitHubRelease.decode(Data("[]".utf8)) == nil)
    }

    @Test func `outcome maps every status`() throws {
        let current = try version("1.0.0")
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v1.1.0")) == .available(try release("v1.1.0")))
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v1.0.0")) == .upToDate)
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v0.9.0")) == .upToDate)
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v1.1.0", prerelease: true)) == .upToDate)
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v1.1.0", draft: true)) == .upToDate)
        #expect(UpdateCheck.outcome(current: current, status: 200, body: Data("<html>".utf8)) == .failed("GitHub sent an answer PACE can’t read."))
        #expect(UpdateCheck.outcome(current: current, status: 404, body: Data()) == .noRelease)
        #expect(UpdateCheck.outcome(current: current, status: 403, body: Data()) == .failed("GitHub is limiting requests. Try again later."))
        #expect(UpdateCheck.outcome(current: current, status: 429, body: Data()) == .failed("GitHub is limiting requests. Try again later."))
        #expect(UpdateCheck.outcome(current: current, status: 500, body: Data()) == .failed("GitHub answered with status 500."))
    }

    @Test func `a release whose tag is not a version is not new`() throws {
        let current = try version("1.0.0")
        // A real answer: ignored, so installs don't retry every hour.
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("release-1.1")) == .upToDate)
        #expect(UpdateCheck.outcome(current: current, status: 200, body: body("v1.1.0-rc1")) == .upToDate)
        // Not a release at all: still a failure.
        #expect(UpdateCheck.outcome(current: current, status: 200, body: Data(#"{"message":"Moved"}"#.utf8))
            == .failed("GitHub sent an answer PACE can’t read."))
    }

    @Test func `automatic checks need every condition`() {
        let ok = UpdateCheck.mayCheckAutomatically(enabled: true, settingsLoaded: true, paused: false, usingTestFolders: false, hasOverride: false)
        #expect(ok)
        #expect(!UpdateCheck.mayCheckAutomatically(enabled: false, settingsLoaded: true, paused: false, usingTestFolders: false, hasOverride: false))
        // settings.json is still an iCloud placeholder: the user's choice is unknown.
        #expect(!UpdateCheck.mayCheckAutomatically(enabled: true, settingsLoaded: false, paused: false, usingTestFolders: false, hasOverride: false))
        #expect(!UpdateCheck.mayCheckAutomatically(enabled: true, settingsLoaded: true, paused: true, usingTestFolders: false, hasOverride: false))
        #expect(!UpdateCheck.mayCheckAutomatically(enabled: true, settingsLoaded: true, paused: false, usingTestFolders: true, hasOverride: false))
        #expect(UpdateCheck.mayCheckAutomatically(enabled: true, settingsLoaded: true, paused: false, usingTestFolders: true, hasOverride: true))
    }

    @Test func `is due once a day`() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        #expect(UpdateCheck.isDue(lastSuccess: nil, now: now))
        #expect(!UpdateCheck.isDue(lastSuccess: now.addingTimeInterval(-23 * 3600), now: now))
        #expect(UpdateCheck.isDue(lastSuccess: now.addingTimeInterval(-24 * 3600), now: now))
        // The Mac's clock was set back: check instead of waiting for the old date.
        #expect(UpdateCheck.isDue(lastSuccess: now.addingTimeInterval(120), now: now))
        #expect(!UpdateCheck.isDue(lastSuccess: now.addingTimeInterval(30), now: now))
    }

    @Test func `release page comes from the repo, not the answer`() throws {
        #expect(UpdateCheck.releasePage(for: try release("v1.1.0")).absoluteString
            == "https://github.com/ahmadrio/pace-launcher/releases/tag/v1.1.0")
        #expect(UpdateCheck.latestReleaseAPI.absoluteString
            == "https://api.github.com/repos/ahmadrio/pace-launcher/releases/latest")
        #expect(GitHubRelease.decode(body("v1.2.3/../x")) == nil)
    }

    @Test func `restores a remembered release from its tag`() throws {
        let restored = try #require(GitHubRelease(tag: "v1.1.0"))
        #expect(restored == (try release("v1.1.0")))
        #expect(GitHubRelease(tag: "nightly") == nil)
        #expect(GitHubRelease(tag: "v1.2.3/../x") == nil)
    }

    @Test func `announces each version once`() throws {
        #expect(UpdateCheck.shouldAnnounce(try release("v1.1.0"), announced: nil))
        #expect(!UpdateCheck.shouldAnnounce(try release("v1.1"), announced: "1.1.0"))
        #expect(UpdateCheck.shouldAnnounce(try release("v1.2.0"), announced: "1.1.0"))
    }

    @Test func `a new version is announced whatever the notification permission`() {
        #expect(UpdateCheck.announcement(for: .allowed) == .init(notify: true, showMessage: false, askPermission: false))
        #expect(UpdateCheck.announcement(for: .denied) == .init(notify: false, showMessage: true, askPermission: false))
        // The prompt can stay unanswered, so the message does not wait for it.
        #expect(UpdateCheck.announcement(for: .notAsked) == .init(notify: false, showMessage: true, askPermission: true))
    }

    @Test func `the download comes from the repo and is named by version`() throws {
        #expect(UpdateCheck.downloadURL(for: try release("v1.2.0")).absoluteString
            == "https://github.com/ahmadrio/pace-launcher/releases/download/v1.2.0/PACE-Launcher-1.2.0.dmg")
        // The file always has three numbers (scripts/package-release.sh).
        #expect(UpdateCheck.downloadURL(for: try release("v2")).absoluteString
            == "https://github.com/ahmadrio/pace-launcher/releases/download/v2/PACE-Launcher-2.0.0.dmg")
    }

    @Test func `only the offered, newer version may be installed`() throws {
        let current = try version("1.0.0")
        let offered = try release("v1.2.0")
        #expect(UpdateCheck.mayInstall(version: "1.2.0", offered: offered, current: current))
        #expect(!UpdateCheck.mayInstall(version: "1.3.0", offered: offered, current: current))
        #expect(!UpdateCheck.mayInstall(version: nil, offered: offered, current: current))
        #expect(!UpdateCheck.mayInstall(version: "nightly", offered: offered, current: current))
        // A signed old release must not come back as an "update".
        #expect(!UpdateCheck.mayInstall(version: "0.9.0", offered: try release("v0.9.0"), current: current))
        #expect(!UpdateCheck.mayInstall(version: "1.0.0", offered: try release("v1.0.0"), current: current))
    }

    @Test func `PACE replaces itself only where that can work`() {
        func can(_ path: String, writable: Bool = true) -> Bool {
            UpdateCheck.canReplaceApp(atPath: path, isWritable: writable)
        }
        #expect(can("/Applications/PACE Launcher.app"))
        #expect(can("/Users/me/Applications/PACE Launcher.app"))
        #expect(!can("/Applications/PACE Launcher.app", writable: false))
        #expect(!can("/private/var/folders/x/T/AppTranslocation/1234/d/PACE Launcher.app"))
        // Opened from the DMG, which is read-only.
        #expect(!can("/Volumes/PACE Launcher/PACE Launcher.app", writable: false))
        // `swift run`: no bundle to replace.
        #expect(!can("/Users/me/pace/.build/debug"))
    }

    @Test func `an update that needs a newer macOS is recognised`() {
        let mac = OperatingSystemVersion(majorVersion: 27, minorVersion: 2, patchVersion: 1)
        #expect(UpdateCheck.canRun(minimumSystem: "27.0", on: mac))
        #expect(UpdateCheck.canRun(minimumSystem: "27.2.1", on: mac))
        #expect(UpdateCheck.canRun(minimumSystem: "26", on: mac))
        #expect(!UpdateCheck.canRun(minimumSystem: "27.2.2", on: mac))
        #expect(!UpdateCheck.canRun(minimumSystem: "27.4", on: mac))
        #expect(!UpdateCheck.canRun(minimumSystem: "28.0", on: mac))
        // PACE always names one; anything else can't be judged.
        #expect(!UpdateCheck.canRun(minimumSystem: nil, on: mac))
        #expect(!UpdateCheck.canRun(minimumSystem: "later", on: mac))
    }
}
