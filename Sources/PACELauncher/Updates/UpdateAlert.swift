import AppKit
import PACELauncherCore

/// The answer to "Check for Updates", as a standard dialog.
enum UpdateAlert {
    /// `install` returns true when it opened the browser instead.
    static func show(_ outcome: UpdateCheck.Outcome, current: AppVersion, canInstall: Bool, install: () -> Bool) {
        let alert = NSAlert()
        switch outcome {
        case .available(let release):
            alert.messageText = "PACE Launcher \(release.version) is available"
            alert.informativeText = canInstall
                ? "You have \(current). PACE downloads the new version, installs it and reopens."
                : "You have \(current). Download opens the release page in your browser. Install the new version the same way as the first one."
            alert.addButton(withTitle: canInstall ? "Install" : "Download")
            alert.addButton(withTitle: "Later")
        case .upToDate:
            alert.messageText = "PACE Launcher \(current) is up to date."
        case .noRelease:
            alert.messageText = "No release is published on GitHub yet."
        case .failed(let reason):
            alert.alertStyle = .warning
            alert.messageText = "Couldn’t check for updates"
            alert.informativeText = reason
        }
        NSApp.activate()
        let response = alert.runModal()
        if case .available = outcome, response == .alertFirstButtonReturn, install() {
            // The browser takes focus; deactivating now could give it to
            // the previous app instead and leave the page behind.
            return
        }
        giveBackFocus()
    }

    /// An update the user asked for did not work; the old version still runs.
    static func showFailure(_ reason: String, openPage: () -> Void) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Couldn’t install the update"
        alert.informativeText = reason
        alert.addButton(withTitle: "Open Download Page")
        alert.addButton(withTitle: "Close")
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn {
            openPage()
            return
        }
        giveBackFocus()
    }

    private static func giveBackFocus() {
        // Hand focus back unless Settings or the welcome window is open.
        let windowOpen = NSApp.windows.contains { $0.isVisible && !($0 is NSPanel) && $0.styleMask.contains(.titled) }
        if !windowOpen { NSApp.deactivate() }
    }
}
