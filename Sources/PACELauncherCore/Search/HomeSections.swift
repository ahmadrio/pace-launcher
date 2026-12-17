import Foundation

/// What the root list shows before anything is typed.
public enum HomeSections {
    /// The most frecent items, without those another section already shows.
    public static func frequent<ID: Hashable>(rankedIDs: [ID], excluding shown: Set<ID>, limit: Int) -> [ID] {
        Array(rankedIDs.lazy.filter { !shown.contains($0) }.prefix(limit))
    }
}
