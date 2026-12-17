import Foundation

/// An app that is running right now, as the launcher lists it.
public struct RunningAppInfo: Sendable, Hashable {
    public let bundleID: String?
    public let name: String
    public let path: String

    public init(bundleID: String?, name: String, path: String) {
        self.bundleID = bundleID
        self.name = name
        self.path = path
    }

    /// The same id an indexed app has, so usage is shared.
    public var usageID: String {
        "app:" + key
    }

    /// Bundle id, or the path when there is none.
    public var key: String {
        bundleID ?? path
    }
}

public enum RunningAppOrder {
    /// Like ⌘Tab: the app active most recently first. The app in front
    /// goes last, so the first row takes you somewhere else. Apps not seen
    /// active since launch follow, by frecency (keyed by usage id), then name.
    public static func sorted(
        _ apps: [RunningAppInfo],
        lastActive: [String: Date],
        frontmost: String?,
        frecency: (String) -> Double
    ) -> [RunningAppInfo] {
        apps.sorted { lhs, rhs in
            let lhsFront = lhs.key == frontmost
            let rhsFront = rhs.key == frontmost
            if lhsFront != rhsFront { return rhsFront }
            switch (lastActive[lhs.key], lastActive[rhs.key]) {
            case let (l?, r?) where l != r: return l > r
            case (_?, nil): return true
            case (nil, _?): return false
            default: break
            }
            let lhsScore = frecency(lhs.usageID)
            let rhsScore = frecency(rhs.usageID)
            if lhsScore != rhsScore { return lhsScore > rhsScore }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }
}
