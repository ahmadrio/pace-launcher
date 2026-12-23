import Foundation

/// One Claude plan limit: the 5-hour session or the week.
public struct ClaudeLimit: Equatable, Sendable {
    public enum Kind: Sendable {
        case session, week
    }

    public enum Level: Int, Comparable, Sendable {
        case normal, warning, critical, full

        public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }

    public let kind: Kind
    /// 0–100.
    public let percent: Double
    /// nil while the limit has not started counting.
    public let resetsAt: Date?
    /// When the limit reset, if nothing was reported since. The use is then
    /// unknown: claude.ai counts too, and PACE only hears from Claude Code.
    public let endedAt: Date?

    public init(kind: Kind, percent: Double, resetsAt: Date?, endedAt: Date? = nil) {
        self.kind = kind
        self.percent = min(max(percent, 0), 100)
        self.resetsAt = resetsAt
        self.endedAt = endedAt
    }

    public var title: String {
        switch kind {
        case .session: "Session"
        case .week: "Week"
        }
    }

    /// Rounded down, so 99.6% never reads as 100%; "–" while unknown.
    public var percentText: String { endedAt == nil ? "\(Int(percent))%" : "–" }

    public var level: Level {
        switch percent {
        case 100...: .full
        case 90...: .critical
        case 75...: .warning
        default: .normal
        }
    }

    /// Unknown once the reset time has passed, until the next report.
    public func current(at now: Date) -> ClaudeLimit {
        guard let resetsAt, resetsAt <= now else { return self }
        return ClaudeLimit(kind: kind, percent: 0, resetsAt: nil, endedAt: resetsAt)
    }

    /// When the limit runs out if use goes on at its average pace so far.
    /// nil when it lasts until the reset, or when it is too early to tell.
    public func runsOut(now: Date) -> Date? {
        let duration: TimeInterval = kind == .session ? 5 * 3600 : 7 * 24 * 3600
        guard let resetsAt, resetsAt > now, percent >= 20, percent < 100 else { return nil }
        let elapsed = duration - resetsAt.timeIntervalSince(now)
        guard elapsed >= duration * 0.1 else { return nil }
        let end = now.addingTimeInterval((100 - percent) * elapsed / percent)
        return end < resetsAt ? end : nil
    }

    /// The server's reset time can shift slightly between answers.
    func isSamePeriod(as other: ClaudeLimit) -> Bool {
        guard let resetsAt, let otherReset = other.resetsAt else { return false }
        return abs(resetsAt.timeIntervalSince(otherReset)) < 120
    }
}

/// The plan limits Claude Code last reported.
public struct ClaudeUsage: Equatable, Sendable {
    public var session: ClaudeLimit?
    public var week: ClaudeLimit?
    public var savedAt: Date

    public init(session: ClaudeLimit?, week: ClaudeLimit?, savedAt: Date) {
        self.session = session
        self.week = week
        self.savedAt = savedAt
    }

    public var limits: [ClaudeLimit] { [session, week].compactMap { $0 } }

    public func current(at now: Date) -> ClaudeUsage {
        ClaudeUsage(session: session?.current(at: now), week: week?.current(at: now), savedAt: savedAt)
    }

    /// Reads the file `ClaudeStatusLine.script` writes; nil if it is not one.
    public static func decode(_ data: Data) -> ClaudeUsage? {
        guard let file = try? JSONDecoder().decode(File.self, from: data) else { return nil }
        func limit(_ kind: ClaudeLimit.Kind, _ window: File.Window?) -> ClaudeLimit? {
            guard let window, let percent = window.used_percentage else { return nil }
            return ClaudeLimit(kind: kind, percent: percent, resetsAt: window.resets_at.map { Date(timeIntervalSince1970: $0) })
        }
        let usage = ClaudeUsage(
            session: limit(.session, file.rate_limits.five_hour), week: limit(.week, file.rate_limits.seven_day),
            savedAt: Date(timeIntervalSince1970: file.saved_at)
        )
        return usage.limits.isEmpty ? nil : usage
    }

    /// Adds a newer report. Several Claude Code sessions write the same
    /// file, and an idle one can repeat old numbers: use only grows within
    /// a period, and an earlier reset time is old news.
    public func merging(_ new: ClaudeUsage) -> ClaudeUsage {
        func newest(_ old: ClaudeLimit?, _ new: ClaudeLimit?) -> ClaudeLimit? {
            guard let old, let new else { return new ?? old }
            if new.isSamePeriod(as: old) { return new.percent >= old.percent ? new : old }
            if let oldReset = old.resetsAt, let newReset = new.resetsAt, newReset < oldReset { return old }
            return new
        }
        return ClaudeUsage(session: newest(session, new.session), week: newest(week, new.week), savedAt: max(savedAt, new.savedAt))
    }

    private struct File: Decodable {
        struct Limits: Decodable {
            let five_hour: Window?
            let seven_day: Window?
        }
        struct Window: Decodable {
            let used_percentage: Double?
            let resets_at: Double?
        }
        let rate_limits: Limits
        let saved_at: Double
    }
}

/// Something worth a short message in the notch.
public enum ClaudeUsageAlert: Equatable, Sendable {
    /// A limit passed 75, 90 or 100%.
    case reached(ClaudeLimit)
    /// A session that was nearly used up started over.
    case sessionReset

    /// The most important change between two reports. Each level is
    /// announced once per limit period.
    public static func between(_ old: ClaudeUsage, _ new: ClaudeUsage) -> ClaudeUsageAlert? {
        let pairs = [(old.session, new.session), (old.week, new.week)]
        let reached = pairs.compactMap { before, after -> ClaudeLimit? in
            guard let before, let after else { return nil }
            return after.level > (after.isSamePeriod(as: before) ? before.level : .normal) ? after : nil
        }
        if let highest = reached.max(by: { $0.percent < $1.percent }) { return .reached(highest) }
        if let before = old.session, before.level >= .warning,
           let after = new.session, after.level == .normal, !after.isSamePeriod(as: before) {
            return .sessionReset
        }
        return nil
    }

    public func message(now: Date) -> String {
        switch self {
        case .sessionReset:
            return "Claude session reset"
        case .reached(let limit):
            let status = limit.level == .full ? "\(limit.title) limit reached" : "\(limit.title) at \(limit.percentText)"
            guard let resetsAt = limit.resetsAt else { return status }
            return "\(status) · resets in \(ClaudeUsageTime.short(resetsAt.timeIntervalSince(now)))"
        }
    }
}

public enum ClaudeUsageTime {
    /// "45m", "2h 10m", "3d 4h". Rounded up to the minute.
    public static func short(_ interval: TimeInterval) -> String {
        let minutes = max(1, Int((interval / 60).rounded(.up)))
        let (days, hours, rest) = (minutes / 1440, minutes % 1440 / 60, minutes % 60)
        if days > 0 { return hours > 0 ? "\(days)d \(hours)h" : "\(days)d" }
        if hours > 0 { return rest > 0 ? "\(hours)h \(rest)m" : "\(hours)h" }
        return "\(rest)m"
    }

    public static func ago(_ date: Date, now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        return minutes < 1 ? "just now" : "\(short(Double(minutes) * 60)) ago"
    }
}
