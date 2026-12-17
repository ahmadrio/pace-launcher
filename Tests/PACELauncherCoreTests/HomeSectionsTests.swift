import Foundation
import Testing
@testable import PACELauncherCore

struct RunningAppOrderTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func app(_ name: String) -> RunningAppInfo {
        RunningAppInfo(bundleID: "com.test." + name.lowercased(), name: name, path: "/Applications/\(name).app")
    }

    @Test func `most recently active comes first`() {
        let apps = [app("Mail"), app("Safari"), app("Notes")]
        let lastActive = [
            "com.test.mail": now.addingTimeInterval(-300),
            "com.test.safari": now.addingTimeInterval(-10),
            "com.test.notes": now.addingTimeInterval(-60),
        ]
        let sorted = RunningAppOrder.sorted(apps, lastActive: lastActive, frontmost: nil, frecency: { _ in 0 })
        #expect(sorted.map(\.name) == ["Safari", "Notes", "Mail"])
    }

    @Test func `frontmost app goes last`() {
        let apps = [app("Mail"), app("Safari")]
        let lastActive = ["com.test.mail": now.addingTimeInterval(-300), "com.test.safari": now]
        let sorted = RunningAppOrder.sorted(apps, lastActive: lastActive, frontmost: "com.test.safari", frecency: { _ in 0 })
        #expect(sorted.map(\.name) == ["Mail", "Safari"])
    }

    @Test func `apps never seen active follow, by frecency then name`() {
        let apps = [app("Zed"), app("Books"), app("Calendar"), app("Mail")]
        let lastActive = ["com.test.mail": now]
        let frecency: (String) -> Double = { $0 == "app:com.test.zed" ? 3 : 0 }
        let sorted = RunningAppOrder.sorted(apps, lastActive: lastActive, frontmost: nil, frecency: frecency)
        #expect(sorted.map(\.name) == ["Mail", "Zed", "Books", "Calendar"])
    }

    @Test func `app without bundle id is keyed by path`() {
        let loose = RunningAppInfo(bundleID: nil, name: "Tool", path: "/opt/Tool.app")
        #expect(loose.usageID == "app:/opt/Tool.app")
        #expect(app("Mail").usageID == "app:com.test.mail")
    }

    @Test func `no running apps gives an empty list`() {
        #expect(RunningAppOrder.sorted([], lastActive: [:], frontmost: "x", frecency: { _ in 0 }).isEmpty)
    }
}

struct HomeSectionsTests {
    @Test func `drops items already shown and keeps order`() {
        let frequent = HomeSections.frequent(rankedIDs: ["a", "b", "c", "d"], excluding: ["b", "d"], limit: 8)
        #expect(frequent == ["a", "c"])
    }

    @Test func `stops at the limit after dropping`() {
        let ids = (1...12).map { "item\($0)" }
        let frequent = HomeSections.frequent(rankedIDs: ids, excluding: ["item1"], limit: 8)
        #expect(frequent.count == 8)
        #expect(frequent.first == "item2")
        #expect(frequent.last == "item9")
    }

    @Test func `nothing used gives an empty section`() {
        #expect(HomeSections.frequent(rankedIDs: [String](), excluding: [], limit: 8).isEmpty)
    }
}
