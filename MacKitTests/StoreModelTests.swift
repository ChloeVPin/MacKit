import Foundation
import MacKitCore
import Testing

@Suite struct StoreModelTests {
    // MARK: Loading the list

    @Test func `leaving the page doesn't stop the list from loading`() async {
        let backend = PretendStore([PretendStore.app("Clock")])
        let store = StoreModel(backend: backend)
        backend.setSlow(true)

        let page = Task { await store.loadIfNeeded() }
        #expect(await eventually { backend.listRequests == 1 })
        page.cancel()
        try? await Task.sleep(for: .milliseconds(30))
        backend.setSlow(false)

        #expect(await eventually { store.phase != .loading })
        #expect(store.phase == .ready)
        #expect(store.apps.count == 1)
    }

    @Test func `asking for the list twice at once fetches it once`() async {
        let backend = PretendStore([PretendStore.app("Clock")])
        let store = StoreModel(backend: backend)
        backend.setSlow(true)

        let pages = [Task { await store.loadIfNeeded() }, Task { await store.reload() }, Task { await store.reload() }]
        #expect(await eventually { backend.listRequests > 0 })
        try? await Task.sleep(for: .milliseconds(30))
        backend.setSlow(false)
        for page in pages { await page.value }

        #expect(backend.listRequests == 1)
        #expect(store.phase == .ready)
    }

    @Test func `a list that couldn't be fetched is tried again on the next visit`() async {
        let backend = PretendStore([PretendStore.app("Clock")])
        let store = StoreModel(backend: backend)
        backend.setOffline(true)
        await store.loadIfNeeded()
        guard case .failed = store.phase else { return #expect(Bool(false), "The first load should fail") }

        backend.setOffline(false)
        await store.loadIfNeeded()
        #expect(store.phase == .ready)

        await store.loadIfNeeded()
        #expect(backend.listRequests == 2, "A list that's showing isn't fetched again")
    }

    // MARK: Looking for installed apps

    @Test func `installed apps are looked for away from the main thread`() async {
        let backend = PretendStore([PretendStore.app("Clock"), PretendStore.app("Notes")], installed: ["Clock.app": "2.0"])
        let store = StoreModel(backend: backend)
        await store.loadIfNeeded()
        await store.refreshInstalled()

        #expect(store.installed == ["Clock": "2.0"])
        #expect(!backend.lookups.isEmpty)
        #expect(!backend.lookups.contains { $0.onMainThread })
    }

    @Test func `reloading also notices apps that were removed in Finder`() async throws {
        let clock = PretendStore.app("Clock")
        let backend = PretendStore([clock], installed: ["Clock.app": "2.0"])
        let store = StoreModel(backend: backend)
        await store.loadIfNeeded()
        #expect(store.isInstalled(clock))

        try backend.uninstall(clock)
        await store.reload()
        #expect(!store.isInstalled(clock))
    }

    @Test func `an app removed during the search doesn't come back`() async {
        let clock = PretendStore.app("Clock"), notes = PretendStore.app("Notes")
        let backend = PretendStore([clock, notes], installed: ["Clock.app": "2.0", "Notes.app": "2.0"])
        let store = StoreModel(backend: backend)
        await store.loadIfNeeded()

        // Clock has just been read as installed when it goes to the Trash.
        backend.interruptNextLookup { DispatchQueue.main.sync { MainActor.assumeIsolated { try? store.uninstall(clock) } } }
        await store.refreshInstalled()

        #expect(store.installed == ["Notes": "2.0"])
    }

    @Test func `installing an app looks up that app again, and any other with its file name`() async {
        let clock = PretendStore.app("Clock"), beta = PretendStore.app("Clock Beta", file: "Clock.app")
        let backend = PretendStore([clock, beta] + (0..<50).map { PretendStore.app("Other \($0)") })
        let store = StoreModel(backend: backend)
        await store.loadIfNeeded()
        backend.forgetLookups()

        store.install(clock)
        #expect(await eventually { store.isInstalled(clock) })
        #expect(store.isInstalled(beta))
        #expect(backend.lookups.map(\.file) == ["Clock.app", "Clock.app"])

        backend.forgetLookups()
        #expect(throws: Never.self) { try store.uninstall(clock) }
        #expect(store.installed.isEmpty)
        #expect(backend.lookups.map(\.file) == ["Clock.app", "Clock.app"])
    }

    // MARK: Updates

    @Test func `an app that updates itself isn't counted as an update`() async {
        let clock = PretendStore.app("Clock"), browser = PretendStore.app("Browser", updatesItself: true)
        let backend = PretendStore([clock, browser], installed: ["Clock.app": "1.0", "Browser.app": "1.0"])
        let store = StoreModel(backend: backend)
        await store.loadIfNeeded()

        #expect(store.hasUpdate(clock))
        #expect(!store.hasUpdate(browser))
        #expect(store.hasNewerVersion(browser), "Its own page still offers the newer version")
        #expect(store.updateCount == 1)
    }
}
