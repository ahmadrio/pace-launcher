import Foundation
import Testing
@testable import PACELauncherCore

private let now = Date(timeIntervalSince1970: 1_797_354_000)
private let hour: TimeInterval = 3600

private func limit(_ percent: Double, _ kind: ClaudeLimit.Kind = .session, resetsIn: TimeInterval? = 2 * hour) -> ClaudeLimit {
    ClaudeLimit(kind: kind, percent: percent, resetsAt: resetsIn.map { now.addingTimeInterval($0) })
}

private func usage(_ session: ClaudeLimit?, _ week: ClaudeLimit? = nil) -> ClaudeUsage {
    ClaudeUsage(session: session, week: week, savedAt: now)
}

struct ClaudeUsageTests {
    @Test func `reads the saved limits`() throws {
        let file = #"{"rate_limits":{"five_hour":{"used_percentage":34.6,"resets_at":1797361200},"seven_day":{"used_percentage":12,"resets_at":1797552000}},"saved_at":1797354000}"#
        let found = try #require(ClaudeUsage.decode(Data(file.utf8)))
        #expect(found.session == limit(34.6))
        #expect(found.session?.percentText == "34%")
        #expect(found.week?.percent == 12)
        #expect(found.savedAt == now)
    }

    @Test func `either limit can be missing`() {
        let onlyWeek = #"{"rate_limits":{"five_hour":null,"seven_day":{"used_percentage":12,"resets_at":1797552000}},"saved_at":1797354000}"#
        #expect(ClaudeUsage.decode(Data(onlyWeek.utf8))?.limits.count == 1)
        for bad in ["", "{}", "[]", #"{"rate_limits":{},"saved_at":1}"#, #"{"rate_limits":null,"saved_at":1}"#] {
            #expect(ClaudeUsage.decode(Data(bad.utf8)) == nil, "\(bad)")
        }
    }

    @Test func `an idle session does not bring back old numbers`() {
        // Same period: use only grows.
        #expect(usage(limit(50)).merging(usage(limit(30))).session == limit(50))
        #expect(usage(limit(50)).merging(usage(limit(60))).session == limit(60))
        // An earlier period is old, a later one is new.
        #expect(usage(limit(5, resetsIn: 5 * hour)).merging(usage(limit(90, resetsIn: hour))).session == limit(5, resetsIn: 5 * hour))
        #expect(usage(limit(90, resetsIn: hour)).merging(usage(limit(5, resetsIn: 5 * hour))).session == limit(5, resetsIn: 5 * hour))
        // Claude Code leaves out a limit it does not know.
        #expect(usage(limit(50), limit(10, .week)).merging(usage(limit(60))).week == limit(10, .week))
    }

    @Test func `is unknown after the reset, until the next report`() {
        let later = now.addingTimeInterval(3 * hour)
        let ended = limit(80).current(at: later)
        // Use on claude.ai may have started already, so it does not claim 0%.
        #expect(ended.percentText == "–")
        #expect(ended.endedAt == now.addingTimeInterval(2 * hour))
        #expect(ended.percent == 0 && ended.resetsAt == nil && ended.level == .normal)
        #expect(ended.current(at: later.addingTimeInterval(hour)) == ended)
        #expect(limit(80).current(at: now) == limit(80))
        // Claude Code itself can report 0%.
        #expect(limit(0, resetsIn: nil).current(at: later).percentText == "0%")
        #expect(limit(0, resetsIn: nil).endedAt == nil)
    }

    @Test func `only a newer report replaces an unknown limit`() {
        let later = now.addingTimeInterval(3 * hour)
        let ended = usage(limit(80), limit(10, .week, resetsIn: 50 * hour)).current(at: later)
        #expect(ended.session?.percentText == "–")
        #expect(ended.week?.percentText == "10%")
        #expect(ended.merging(usage(limit(2, resetsIn: 7 * hour))).current(at: later).session?.percentText == "2%")
        // An idle session repeats the old report.
        #expect(ended.merging(usage(limit(80))).current(at: later) == ended)
        // A report without the session leaves it unknown.
        #expect(ended.merging(usage(nil, limit(11, .week, resetsIn: 50 * hour))).session?.percentText == "–")
    }

    @Test func `announces the reset once, not again with the next report`() {
        let later = now.addingTimeInterval(3 * hour)
        let ended = usage(limit(95)).current(at: later)
        #expect(ClaudeUsageAlert.between(usage(limit(95)), ended) == .sessionReset)
        #expect(ClaudeUsageAlert.between(ended, usage(limit(2, resetsIn: 7 * hour))) == nil)
    }

    @Test func `predicts when a limit runs out`() {
        // 3 of 5 hours gone, 75% used: the last 25% take one more hour.
        #expect(limit(75).runsOut(now: now) == now.addingTimeInterval(hour))
        #expect(limit(30).runsOut(now: now) == nil)
        #expect(limit(90, resetsIn: 4.9 * hour).runsOut(now: now) == nil)
        #expect(limit(100).runsOut(now: now) == nil)
    }

    @Test func `announces each level once`() {
        #expect(ClaudeUsageAlert.between(usage(limit(70)), usage(limit(76))) == .reached(limit(76)))
        #expect(ClaudeUsageAlert.between(usage(limit(76)), usage(limit(80))) == nil)
        #expect(ClaudeUsageAlert.between(usage(limit(80)), usage(limit(92))) == .reached(limit(92)))
        #expect(ClaudeUsageAlert.between(usage(limit(70), limit(89, .week)), usage(limit(76), limit(91, .week))) == .reached(limit(91, .week)))
    }

    @Test func `announces a reset after a busy session`() {
        #expect(ClaudeUsageAlert.between(usage(limit(95, resetsIn: 10)), usage(limit(0, resetsIn: nil))) == .sessionReset)
        #expect(ClaudeUsageAlert.between(usage(limit(95, resetsIn: 10)), usage(limit(2, resetsIn: 5 * hour))) == .sessionReset)
        #expect(ClaudeUsageAlert.between(usage(limit(40, resetsIn: 10)), usage(limit(2, resetsIn: 5 * hour))) == nil)
    }

    @Test func `writes messages and times`() {
        #expect(ClaudeUsageAlert.reached(limit(90)).message(now: now) == "Session at 90% · resets in 2h")
        #expect(ClaudeUsageAlert.reached(limit(100, .week)).message(now: now) == "Week limit reached · resets in 2h")
        #expect(ClaudeUsageTime.short(30) == "1m")
        #expect(ClaudeUsageTime.short(2 * hour + 600) == "2h 10m")
        #expect(ClaudeUsageTime.short(76 * hour) == "3d 4h")
        #expect(ClaudeUsageTime.ago(now, now: now.addingTimeInterval(20)) == "just now")
        #expect(ClaudeUsageTime.ago(now, now: now.addingTimeInterval(130)) == "2m ago")
    }

    @Test func `the setting is valid JSON for any path`() throws {
        for path in ["/Users/me/Library/Application Support/PACE Launcher/claude-status.sh", #"/tmp/it's "odd"\x/s.sh"#] {
            let text = "{" + ClaudeStatusLine.setting(scriptPath: path) + "}"
            let decoded = try JSONDecoder().decode([String: [String: String]].self, from: Data(text.utf8))
            let command = try #require(decoded["statusLine"]?["command"])
            #expect(command.hasPrefix("'/") && command.hasSuffix(".sh'"))
        }
    }

    @Test func `each style says what sits beside the notch`() {
        typealias Style = ClaudeUsageSettings.Style
        #expect(Style.allCases == [.sessionAndWeek, .sessionOnly, .weekOnly, .sessionAndReset, .hidden])
        #expect(Style.sessionAndWeek.left == .sessionPercent && Style.sessionAndWeek.right == .weekPercent)
        #expect(Style.sessionOnly.left == .sessionPercent && Style.sessionOnly.right == nil)
        #expect(Style.weekOnly.left == nil && Style.weekOnly.right == .weekPercent)
        #expect(Style.sessionAndReset.left == .sessionPercent && Style.sessionAndReset.right == .sessionReset)
        #expect(Style.hidden.left == nil && Style.hidden.right == nil)
    }

    @Test func `settings are off by default and survive bad values`() throws {
        #expect(!SettingsData().claudeUsage.isOn)
        let bad = try JSONDecoder().decode(SettingsData.self, from: Data(#"{"claudeUsage":{"isOn":true,"style":"new"}}"#.utf8))
        #expect(bad.claudeUsage.isOn)
        #expect(bad.claudeUsage.style == .sessionAndWeek)
        var data = SettingsData()
        data.claudeUsage.isOn = true
        data.claudeUsage.style = .hidden
        #expect(try JSONDecoder().decode(SettingsData.self, from: JSONEncoder().encode(data)) == data)
    }
}
