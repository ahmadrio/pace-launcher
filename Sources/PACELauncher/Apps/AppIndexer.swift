import PACELauncherCore
import Foundation

/// Keeps the list of installed apps fresh. Scans run off the main actor.
final class AppIndexer {
    private let scanner = AppScanner.standard()
    private var lastScan = Date.distantPast
    private var isScanning = false
    /// Reindex requests the next scan answers: the apps known when asked
    /// (nil before the first scan) and what to do with the summary.
    private var requests: [(known: [AppEntry]?, completion: (String) -> Void)] = []

    private(set) var apps: [AppEntry] = []
    /// Called on the main actor after each completed scan.
    var onUpdate: (() -> Void)?

    /// Rescans when the index is older than `maxAge` seconds.
    func refreshIfStale(maxAge: TimeInterval = 60) {
        guard !isScanning, Date.now.timeIntervalSince(lastScan) > maxAge else { return }
        scan()
    }

    /// Scans now, whatever the index's age, and reports what changed. A scan
    /// already running may have passed a folder before an app arrived in it,
    /// so the answer then comes from a new scan right after.
    func reindex(completion: @escaping (String) -> Void) {
        requests.append((lastScan == .distantPast ? nil : apps, completion))
        if !isScanning { scan() }
    }

    private func scan() {
        isScanning = true
        let answering = requests
        requests = []
        let started = ContinuousClock.now

        Task {
            let entries = await scanner.scanInBackground()
            apps = entries
            lastScan = .now
            isScanning = false
            let elapsed = started.duration(to: .now)
            Log.apps.info("indexed \(entries.count) apps in \(elapsed, privacy: .public)")
            onUpdate?()
            for request in answering {
                request.completion(AppCatalog.indexSummary(old: request.known ?? entries, new: entries))
            }
            if !requests.isEmpty { scan() }
        }
    }
}
