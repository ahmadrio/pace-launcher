import AppKit
import Observation
import PACELauncherCore
import SwiftUI

/// What the island shows, and how large it is.
@Observable
final class IslandModel {
    enum Mode {
        case compact, alert, expanded
    }

    var mode = Mode.compact
    var style = ClaudeUsageSettings.Style.sessionAndWeek
    var alertText = ""
    /// 0 on a screen without a notch.
    var notchWidth: CGFloat = 0
    /// The height of the notch, or of the menu bar.
    var barHeight: CGFloat = 24
    /// Measured from the content.
    var expandedHeight: CGFloat = 180

    /// How far the closed island flares into the menu bar.
    static let ear: CGFloat = 6
    /// The notch, or a small gap on a screen without one.
    var gap: CGFloat { notchWidth > 0 ? notchWidth : 10 }
    var leftWing: CGFloat { Self.width(of: style.left) }
    var rightWing: CGFloat { Self.width(of: style.right) }
    var compactWidth: CGFloat { leftWing + gap + rightWing }
    /// With one wing, the closed island moves sideways so the notch stays
    /// between its edges.
    var compactOffset: CGFloat { (rightWing - leftWing) / 2 }
    var offset: CGFloat { mode == .compact ? compactOffset : 0 }

    /// Includes the flare at the outer top corner. A time ("4h 59m") needs
    /// more room than a percentage ("100%"); an empty side only flares.
    static func width(of wing: ClaudeUsageSettings.Wing?) -> CGFloat {
        switch wing {
        case nil: 2 * ear
        case .sessionReset: 64
        case .sessionPercent, .weekPercent: 56
        }
    }

    /// Each side of the notch fits the title: 28 pt padding, 80 pt of text
    /// and a gap. The notch hides what is behind it, but screenshots don't.
    var expandedWidth: CGFloat { max(380, notchWidth + 2 * 120) }
    var isInvisible: Bool { mode == .compact && style == .hidden }

    var size: CGSize {
        switch mode {
        case .compact: CGSize(width: isInvisible ? max(notchWidth, 120) : compactWidth, height: barHeight)
        case .alert: CGSize(width: max(compactWidth, 320), height: barHeight + 32)
        case .expanded: CGSize(width: expandedWidth, height: expandedHeight)
        }
    }
}

/// A black shape around the notch with Claude's plan limits. Pointing at it
/// opens the details; it never takes the keyboard or activates PACE.
final class IslandController: NSObject {
    private let model = IslandModel()
    private let monitor: ClaudeUsageMonitor
    private let openSettings: () -> Void
    private var panel: NSPanel?
    private var mouseMonitors: [Any] = []
    /// Waits before opening, then watches for the pointer to leave.
    private var hover: Task<Void, Never>?
    private var alert: Task<Void, Never>?

    init(monitor: ClaudeUsageMonitor, openSettings: @escaping () -> Void) {
        self.monitor = monitor
        self.openSettings = openSettings
        super.init()
        monitor.onAlert = { [weak self] in self?.show($0) }
    }

    func apply(_ settings: ClaudeUsageSettings) {
        model.style = settings.style
        if settings.isOn {
            monitor.start()
            open()
        } else {
            monitor.stop()
            close()
        }
    }

    /// Opens the details without the pointer (launcher command).
    func showDetails() {
        guard panel != nil else { return }
        expand(for: .seconds(6))
    }

    private func open() {
        guard panel == nil else { return }
        let panel = IslandPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // Above the menu bar, so the wings beside the notch are visible.
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.ignoresMouseEvents = true
        // Closing the launcher can hide PACE; the island stays.
        panel.canHide = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let view = IslandView(model: model, monitor: monitor, openSettings: { [weak self] in
            self?.collapse()
            self?.openSettings()
        })
        let host = FirstClickHostingView(rootView: view)
        host.sizingOptions = []
        host.safeAreaRegions = []
        panel.contentView = host
        self.panel = panel
        place()
        panel.orderFrontRegardless()

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        // While closed the island lets clicks through, so it follows the
        // pointer itself. Mouse moves need no permission.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved, handler: { [weak self] _ in self?.mouseMoved() }) {
            mouseMonitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: .mouseMoved, handler: { [weak self] event in
            self?.mouseMoved()
            return event
        }) {
            mouseMonitors.append(local)
        }
    }

    private func close() {
        hover?.cancel()
        hover = nil
        alert?.cancel()
        for monitor in mouseMonitors { NSEvent.removeMonitor(monitor) }
        mouseMonitors = []
        NotificationCenter.default.removeObserver(self)
        panel?.orderOut(nil)
        panel = nil
        model.mode = .compact
    }

    @objc private func screensChanged() {
        place()
    }

    /// The screen with the notch, otherwise the one with the menu bar.
    private var screen: NSScreen? {
        NSScreen.screens.first { $0.safeAreaInsets.top > 0 } ?? NSScreen.screens.first
    }

    /// The panel always has room for the open island, so only its content
    /// animates.
    private func place() {
        guard let screen, let panel else { return }
        if screen.safeAreaInsets.top > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            model.notchWidth = screen.frame.width - left.width - right.width
            model.barHeight = screen.safeAreaInsets.top
        } else {
            model.notchWidth = 0
            model.barHeight = max(24, screen.frame.maxY - screen.visibleFrame.maxY)
        }
        let size = NSSize(width: model.expandedWidth + 40, height: 340)
        panel.setFrame(NSRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height), display: true)
    }

    private var isPointed: Bool {
        guard let screen else { return false }
        let size = model.size
        // The pointer stops exactly on the top edge, so reach a bit above it.
        let area = NSRect(x: screen.frame.midX + model.offset - size.width / 2, y: screen.frame.maxY - size.height, width: size.width, height: size.height + 2)
        return area.contains(NSEvent.mouseLocation)
    }

    private func mouseMoved() {
        guard hover == nil, isPointed, NSEvent.pressedMouseButtons == 0 else { return }
        hover = Task { [weak self] in
            // Passing by on the way to a menu does not open it.
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled, let self else { return }
            self.hover = nil
            if self.isPointed { self.expand() }
        }
    }

    /// Stays open while the pointer is on it, and at least for `minimum`.
    private func expand(for minimum: Duration = .zero) {
        alert?.cancel()
        hover?.cancel()
        panel?.ignoresMouseEvents = false
        change(to: .expanded)
        hover = Task { [weak self] in
            try? await Task.sleep(for: minimum)
            var away = 0
            while !Task.isCancelled, away < 3 {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self else { return }
                away = self.isPointed ? 0 : away + 1
            }
            guard !Task.isCancelled else { return }
            self?.collapse()
        }
    }

    private func collapse() {
        hover?.cancel()
        hover = nil
        panel?.ignoresMouseEvents = true
        change(to: .compact)
    }

    private func show(_ found: ClaudeUsageAlert) {
        // The open details already show the new numbers.
        guard panel != nil, model.mode != .expanded else { return }
        model.alertText = found.message(now: .now)
        change(to: .alert)
        alert?.cancel()
        alert = Task { [weak self] in
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled, let self, self.model.mode == .alert else { return }
            self.change(to: .compact)
        }
    }

    private func change(to mode: IslandModel.Mode) {
        let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        withAnimation(calm ? nil : .spring(duration: 0.35, bounce: 0.12)) { model.mode = mode }
    }
}

private final class IslandPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// macOS would move the window below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Buttons work on the first click, although the panel is never key.
private final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
