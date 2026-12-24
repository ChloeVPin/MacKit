import Foundation
import MacKitCore
import Synchronization

/// A store that a test controls: what's on offer, what's installed, and how
/// long each answer takes. It downloads nothing and looks at no real folder.
nonisolated final class PretendStore: StoreBackend {
    struct Offline: Error {}

    private struct State {
        var versions: [String: String] = [:]
        var isOffline = false
        var isSlow = false
        var listRequests = 0
        var lookups: [(file: String, onMainThread: Bool)] = []
        /// Run once, in the middle of the next lookup.
        var interruption: (@Sendable () -> Void)?
    }

    private let state: Mutex<State>
    private let offered: [StoreApp]

    init(_ offered: [StoreApp], installed: [String: String] = [:]) {
        self.offered = offered
        state = Mutex(State(versions: installed))
    }

    static func app(_ id: String, version: String = "2.0", file: String? = nil, updatesItself: Bool = false) -> StoreApp {
        StoreApp(
            id: id, name: id, summary: "", homepage: nil, version: version,
            downloadURL: URL(string: "https://downloads.example.com/\(id).dmg")!, checksum: nil,
            bundles: [.init(source: file ?? "\(id).app", installedName: file ?? "\(id).app")],
            minimumSystem: nil, updatesItself: updatesItself
        )
    }

    // MARK: Test controls

    var listRequests: Int { state.withLock { $0.listRequests } }
    var lookups: [(file: String, onMainThread: Bool)] { state.withLock { $0.lookups } }
    func forgetLookups() { state.withLock { $0.lookups = [] } }
    func setOffline(_ offline: Bool) { state.withLock { $0.isOffline = offline } }
    /// Makes the list wait until this is set back to `false`.
    func setSlow(_ slow: Bool) { state.withLock { $0.isSlow = slow } }
    func interruptNextLookup(_ action: @escaping @Sendable () -> Void) { state.withLock { $0.interruption = action } }

    // MARK: StoreBackend

    func apps(cachedOnly: Bool) async throws -> [StoreApp] {
        if cachedOnly { return [] }
        state.withLock { $0.listRequests += 1 }
        // Stops when it's canceled, the way a real download does.
        while state.withLock({ $0.isSlow }) { try await Task.sleep(for: .milliseconds(2)) }
        if state.withLock({ $0.isOffline }) { throw Offline() }
        return offered
    }

    func installedVersion(of app: StoreApp) -> String? {
        let file = app.bundles[0].installedName
        let (version, interruption) = state.withLock { state in
            state.lookups.append((file, Thread.isMainThread))
            defer { state.interruption = nil }
            return (state.versions[file], state.interruption)
        }
        interruption?()
        return version
    }

    func install(_ app: StoreApp, onStage: @escaping @Sendable (InstallStage) -> Void) async throws(InstallError) {
        state.withLock { $0.versions[app.bundles[0].installedName] = app.displayVersion }
    }

    func uninstall(_ app: StoreApp) throws(InstallError) {
        state.withLock { $0.versions[app.bundles[0].installedName] = nil }
    }

    func installedURL(of app: StoreApp) -> URL? { nil }
    func icon(for app: StoreApp) async -> StoreIcon? { nil }
}

/// Waits for something that happens in another task. Gives up after five
/// seconds, so a failing test ends.
func eventually(_ isTrue: () -> Bool) async -> Bool {
    for _ in 0..<2500 {
        if isTrue() { return true }
        try? await Task.sleep(for: .milliseconds(2))
    }
    return isTrue()
}
