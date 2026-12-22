import Foundation

/// The identifier macOS knows MacKit by, and the one it had through 0.1.1.
///
/// macOS keeps an app's own preferences (for MacKit, the window's size and
/// place) under its identifier, and MacKit names its cache folder the same
/// way. Both are carried over the first time the renamed app opens.
///
/// Undo records don't need it. `HistoryStore.standard()` keeps them in
/// `Application Support/MacKit`, which isn't named after the identifier.
public enum AppIdentity {
    public static let current = "com.chloe.mackit"
    public static let earlier = "dev.mackit.MacKit"

    private static let carriedOverKey = "carriedOverEarlierIdentity"

    /// Brings over what the earlier identifier holds. Does its work once;
    /// after that it returns straight away. Nothing already saved under the
    /// new identifier is replaced, and the earlier preferences stay where
    /// they are for anyone who goes back to an older version.
    public static func carryOver() {
        carryOver(from: earlier, to: current, defaults: .standard, caches: .cachesDirectory)
    }

    static func carryOver(from earlier: String, to current: String, defaults: UserDefaults, caches: URL) {
        // Asked of MacKit's own preferences only: a plain lookup would also
        // find values every app shares.
        let saved = defaults.persistentDomain(forName: current) ?? [:]
        guard saved[carriedOverKey] == nil else { return }
        for (key, value) in defaults.persistentDomain(forName: earlier) ?? [:] where saved[key] == nil {
            defaults.set(value, forKey: key)
        }
        defaults.set(true, forKey: carriedOverKey)

        let files = FileManager.default
        let old = storeCache(for: earlier, in: caches)
        let new = storeCache(for: current, in: caches)
        guard files.fileExists(atPath: old.path(percentEncoded: false)),
              !files.fileExists(atPath: new.path(percentEncoded: false)) else { return }
        // Only a cache: if it can't be moved, it's downloaded again.
        try? files.createDirectory(at: new.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? files.moveItem(at: old, to: new)
    }

    /// Where the store keeps its app list and icons.
    public static func storeCache(for identifier: String = current, in caches: URL = .cachesDirectory) -> URL {
        caches.appending(path: "\(identifier)/Store", directoryHint: .isDirectory)
    }
}
