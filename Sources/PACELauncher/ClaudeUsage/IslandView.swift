import AppKit
import PACELauncherCore
import SwiftUI

/// The island: two small gauges beside the notch, or the open details.
struct IslandView: View {
    let model: IslandModel
    let monitor: ClaudeUsageMonitor
    let openSettings: () -> Void

    var body: some View {
        // Keeps "resets in…" current while the numbers stay the same.
        TimelineView(.everyMinute) { context in
            IslandContent(model: model, monitor: monitor, openSettings: openSettings, tick: context.date)
        }
    }
}

private struct IslandContent: View {
    let model: IslandModel
    let monitor: ClaudeUsageMonitor
    let openSettings: () -> Void
    /// Changes every minute, so the body runs again.
    let tick: Date

    var body: some View {
        // Read now, not at the last tick: new numbers arrive between ticks,
        // and a fresh 5-hour session must not read "5h 1m".
        let now = Date.now
        let isOpen = model.mode == .expanded
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                IslandWings(usage: monitor.usage, style: model.style, left: model.leftWing, right: model.rightWing, gap: model.gap, now: now)
                    .frame(width: model.compactWidth, height: model.barHeight)
                    // The open message is centered; its wings stay at the notch.
                    .offset(x: model.compactOffset - model.offset)
                Text(model.alertText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .frame(height: 26)
                    .opacity(model.mode == .alert ? 1 : 0)
            }
            .opacity(isOpen ? 0 : 1)
            .accessibilityHidden(isOpen)

            IslandDetails(usage: monitor.usage, barHeight: model.barHeight, now: now, openSettings: openSettings)
                .frame(width: model.expandedWidth)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }, action: { model.expandedHeight = $0 })
                .opacity(isOpen ? 1 : 0)
                .accessibilityHidden(!isOpen)
        }
        .frame(width: model.size.width, height: model.size.height, alignment: .top)
        .background(.black)
        .clipShape(IslandShape(ear: isOpen ? 10 : IslandModel.ear, corner: isOpen ? 22 : 10))
        .opacity(model.isInvisible ? 0 : 1)
        .offset(x: model.offset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }
}

/// Flat along the screen edge, flaring into it like the notch does.
nonisolated private struct IslandShape: Shape {
    var ear: CGFloat
    var corner: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(ear, corner) }
        set { (ear, corner) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let (left, right) = (rect.minX + ear, rect.maxX - ear)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: left, y: rect.minY + ear), control: CGPoint(x: left, y: rect.minY))
        path.addLine(to: CGPoint(x: left, y: rect.maxY - corner))
        path.addQuadCurve(to: CGPoint(x: left + corner, y: rect.maxY), control: CGPoint(x: left, y: rect.maxY))
        path.addLine(to: CGPoint(x: right - corner, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: right, y: rect.maxY - corner), control: CGPoint(x: right, y: rect.maxY))
        path.addLine(to: CGPoint(x: right, y: rect.minY + ear))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: right, y: rect.minY))
        path.closeSubpath()
        return path
    }
}

private struct IslandWings: View {
    let usage: ClaudeUsage?
    let style: ClaudeUsageSettings.Style
    let left: CGFloat
    let right: CGFloat
    let gap: CGFloat
    let now: Date

    var body: some View {
        HStack(spacing: 0) {
            side(style.left)
                .frame(width: left - IslandModel.ear)
                .padding(.leading, IslandModel.ear)
            Spacer(minLength: gap)
            side(style.right)
                .frame(width: right - IslandModel.ear)
                .padding(.trailing, IslandModel.ear)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Claude usage: session \(usage?.session?.spokenPercent ?? "unknown"), week \(usage?.week?.spokenPercent ?? "unknown")")
    }

    @ViewBuilder private func side(_ wing: ClaudeUsageSettings.Wing?) -> some View {
        switch wing {
        case .sessionPercent:
            number(usage?.session?.percentText ?? "–", level: usage?.session?.level)
        case .weekPercent:
            number(usage?.week?.percentText ?? "–", level: usage?.week?.level)
        case .sessionReset:
            number(usage?.session?.resetsAt.map { ClaudeUsageTime.short($0.timeIntervalSince(now)) } ?? "–", level: nil)
        case nil:
            Color.clear
        }
    }

    /// The color tells the level, so no gauge is needed beside the number.
    private func number(_ text: String, level: ClaudeLimit.Level?) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(level?.color ?? .white)
            .lineLimit(1)
            .fixedSize()
    }
}

private struct IslandDetails: View {
    let usage: ClaudeUsage?
    let barHeight: CGFloat
    let now: Date
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Beside the notch: nothing may sit in the middle of this row.
            HStack {
                Text("Claude usage").font(.system(size: 12, weight: .semibold))
                Spacer()
                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12, weight: .medium))
                        .frame(width: 24, height: 24)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .help("Claude Usage settings")
                .accessibilityLabel("Claude Usage settings")
            }
            .frame(height: max(barHeight, 28))

            if let usage, !usage.limits.isEmpty {
                ForEach(usage.limits, id: \.kind) { limit in
                    LimitRow(limit: limit, now: now)
                }
                if usage.limits.contains(where: { $0.endedAt != nil }) {
                    Text("New numbers appear after Claude’s next answer in a terminal.")
                        .font(.system(size: 11))
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Text("From Claude Code, \(ClaudeUsageTime.ago(usage.savedAt, now: now))")
                    Spacer()
                    Link("Open usage page", destination: URL(string: "https://claude.ai/settings/usage")!)
                        .foregroundStyle(.white)
                }
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.62))
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Waiting for Claude Code").font(.system(size: 13, weight: .semibold))
                    Text("The numbers appear after Claude’s next answer in a terminal. Not connected yet? Click the gear.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.7))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 28)
        .padding(.bottom, 18)
    }
}

private struct LimitRow: View {
    let limit: ClaudeLimit
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(limit.title).font(.system(size: 13, weight: .medium))
                Spacer()
                Text(limit.percentText)
                    .font(.system(size: limit.kind == .session ? 22 : 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(limit.level.color)
                    .accessibilityLabel(limit.spokenPercent)
            }
            Capsule()
                .fill(.white.opacity(0.16))
                .frame(height: 6)
                .overlay(alignment: .leading) {
                    GeometryReader { area in
                        Capsule()
                            .fill(limit.level.color)
                            .frame(width: limit.percent > 0 ? max(6, area.size.width * CGFloat(limit.percent / 100)) : 0)
                    }
                }
            Text(caption)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.62))
            if let end = limit.runsOut(now: now) {
                Text("At this pace it runs out around \(moment(end))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(ClaudeLimit.Level.warning.color)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var caption: String {
        if let endedAt = limit.endedAt { return "Reset at \(moment(endedAt)), no report since" }
        guard let resetsAt = limit.resetsAt else { return "Starts with your next message" }
        return "Resets in \(ClaudeUsageTime.short(resetsAt.timeIntervalSince(now))) (\(moment(resetsAt)))"
    }

    /// The time, with the day when it is not today.
    private func moment(_ date: Date) -> String {
        Calendar.current.isDate(date, inSameDayAs: now)
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }
}

private extension ClaudeLimit {
    /// VoiceOver would skip or misread the dash.
    var spokenPercent: String { endedAt == nil ? percentText : "unknown" }
}

private extension ClaudeLimit.Level {
    var color: Color {
        switch self {
        case .normal: .white
        case .warning: Color(red: 1, green: 0.76, blue: 0.28)
        case .critical, .full: Color(red: 1, green: 0.42, blue: 0.38)
        }
    }
}
