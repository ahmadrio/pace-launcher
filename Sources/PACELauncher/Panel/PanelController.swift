import AppKit
import SwiftUI

/// Shows and hides the launcher panel. Never activates PACE Launcher itself,
/// so the app the user was in stays frontmost.
final class PanelController: NSObject, NSWindowDelegate {
    private static let size = NSSize(width: 720, height: 460)
    /// Clear space around the glass for its shadow.
    private static let margin: CGFloat = 60
    private static var windowSize: NSSize { NSSize(width: size.width + 2 * margin, height: size.height + 2 * margin) }

    let model: LauncherModel
    private let panel: LauncherPanel

    /// The app that was frontmost when the panel was opened: the target for
    /// paste and window commands.
    private(set) var targetApp: NSRunningApplication?

    /// False while another PACE window (Settings) needs the app to stay active.
    var canHideApp: () -> Bool = { true }

    /// Called every time the panel opens, before results are computed.
    var onShow: (() -> Void)?

    init(model: LauncherModel, theme: ThemeController) {
        self.model = model
        panel = LauncherPanel(contentRect: NSRect(origin: .zero, size: Self.windowSize))
        super.init()

        let hosting = NSHostingView(rootView: ThemedRoot(theme: theme, content: LauncherView(model: model)))
        hosting.sizingOptions = []
        hosting.autoresizingMask = [.width, .height]

        // The glass sits inside a larger, clear window: it draws its own lit
        // edge and shadow, which need room and must not be clipped. The
        // window's shadow is off, because its rim cuts the glass corners.
        let container = ClickAwayView(frame: NSRect(origin: .zero, size: Self.windowSize))
        container.onClick = { [weak self] in self?.hide() }
        let glass = NSGlassEffectView(frame: container.bounds.insetBy(dx: Self.margin, dy: Self.margin))
        glass.cornerRadius = Surface.panelRadius
        glass.contentView = hosting
        container.addSubview(glass)
        panel.contentView = container
        // Glass density (tint) and light/dark come from the theme.
        theme.register(panel, glass: glass, content: hosting)
        panel.delegate = self

        model.close = { [weak self] in self?.hide() }
        panel.onKeyEquivalent = { [weak model] event in
            guard let model, let shortcut = KeyShortcut(event: event) else { return false }
            return model.handle(shortcut)
        }
    }

    var isVisible: Bool { panel.isVisible }

    func toggle(mode: LauncherModel.Mode = .root) {
        if isVisible, model.mode == mode {
            hide()
        } else {
            show(mode: mode)
        }
    }

    func show(mode: LauncherModel.Mode = .root) {
        let front = NSWorkspace.shared.frontmostApplication
        if front?.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            targetApp = front
        }
        onShow?()
        model.reset(to: mode)
        position()
        panel.makeKeyAndOrderFront(nil)
        if let field = model.searchField {
            panel.makeFirstResponder(field)
        }
        Log.panel.info("shown; key=\(self.panel.isKeyWindow) target=\(self.targetApp?.bundleIdentifier ?? "none", privacy: .public)")
    }

    func hide() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        // Reopening the app (Finder, `open`) activates PACE; hand focus back
        // to the previous app, as if PACE had never been activated.
        if NSApp.isActive, canHideApp() {
            NSApp.hide(nil)
        }
        Log.panel.info("hidden")
    }

    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    /// Centers the panel horizontally, slightly above the middle of the
    /// screen under the mouse (NSScreen.main is unreliable without a key window).
    private func position() {
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) })
            ?? NSScreen.main ?? NSScreen.screens.first
        else { return }

        let visible = screen.visibleFrame
        let x = visible.midX - Self.size.width / 2
        let y = max(visible.minY, visible.maxY - visible.height * 0.18 - Self.size.height)
        let glass = NSRect(x: x.rounded(), y: y.rounded(), width: Self.size.width, height: Self.size.height)
        panel.setFrame(glass.insetBy(dx: -Self.margin, dy: -Self.margin), display: false)
    }
}

/// The clear margin around the glass. A click on the glass's shadow lands
/// here instead of in the app below, and closes the panel like any click
/// outside it.
private final class ClickAwayView: NSView {
    var onClick: () -> Void = {}

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onClick() }
    override func rightMouseDown(with event: NSEvent) { onClick() }
}
