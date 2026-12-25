import AppKit
import SwiftUI

/// The Settings window. Unlike the panels it activates PACE, since forms,
/// pickers and color wells need normal focus; closing it hands focus back.
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model = SettingsWindowModel()
    private let settings: SettingsStore
    private let scripts: ScriptLibrary
    private let autoExpand: AutoExpandController
    private let sync: SyncController
    private let shortcuts: ShortcutRecorder
    private let clipboard: ClipboardMaintenance
    private let quicklinks: QuicklinkEditor
    private let updates: UpdateChecker
    private let notifier: UpdateNotifier
    private let claudeUsage: ClaudeUsageMonitor
    private var window: NSWindow?
    /// A quicklink form is open and not saved yet.
    var hasOpenForm: Bool { isVisible && quicklinks.draft != nil }

    init(settings: SettingsStore, scripts: ScriptLibrary, autoExpand: AutoExpandController, sync: SyncController, shortcuts: ShortcutRecorder, clipboard: ClipboardMaintenance, updates: UpdateChecker, notifier: UpdateNotifier, claudeUsage: ClaudeUsageMonitor) {
        self.settings = settings
        self.scripts = scripts
        self.autoExpand = autoExpand
        self.sync = sync
        self.shortcuts = shortcuts
        self.clipboard = clipboard
        self.updates = updates
        self.notifier = notifier
        self.claudeUsage = claudeUsage
        quicklinks = QuicklinkEditor(settings: settings)
    }

    var isVisible: Bool { window?.isVisible ?? false }

    /// `addQuicklink` opens Quicklinks with an empty form ("Create Quicklink").
    func show(section: SettingsSection = .general, addQuicklink: Bool = false) {
        model.section = addQuicklink ? .quicklinks : section
        if addQuicklink { quicklinks.startAdding() }
        // Shortcuts › Scripts lists what is on disk now.
        scripts.reload()
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        // A form left open would come back days later and could overwrite newer data.
        quicklinks.cancel()
        shortcuts.stop()
        NSApp.deactivate()
    }

    /// Leaving Settings (another app, the launcher, Notes) ends a pending
    /// shortcut recording, so PACE's hotkeys never stay paused.
    func windowDidResignKey(_ notification: Notification) {
        shortcuts.stop()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 560),
            // Full size: the glass sidebar and title bar float over the content.
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "PACE Launcher Settings"
        window.isReleasedWhenClosed = false
        window.delegate = self
        shortcuts.window = window
        window.toolbarStyle = .unified
        // A hosting controller hands SwiftUI's title and toolbar to the window.
        let hosting = NSHostingController(rootView: SettingsView(model: model, settings: settings, scripts: scripts, autoExpand: autoExpand, sync: sync, shortcuts: shortcuts, clipboard: clipboard, quicklinks: quicklinks, updates: updates, notifier: notifier, claudeUsage: claudeUsage))
        hosting.sceneBridgingOptions = [.title, .toolbars]
        hosting.sizingOptions = [.minSize]
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 760, height: 560))
        if !window.setFrameUsingName("PACESettingsWindow") {
            window.center()
        }
        window.setFrameAutosaveName("PACESettingsWindow")
        return window
    }
}
