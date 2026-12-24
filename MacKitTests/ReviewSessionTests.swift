import Foundation
import MacKitCore
import Testing

@Suite struct ReviewSessionTests {
    /// Runs a review of two Finder settings, where some of the writes fail.
    private func review(failing keys: [String]) async throws -> ReviewSession {
        let system = InMemorySystem()
        for key in keys { system.failWrites(to: key) }
        let ids = ["finder.path-bar", "finder.status-bar"]
        let model = AppModel(
            tweaks: Catalog.tweaks(home: URL(filePath: "/Users/sample")).filter { ids.contains($0.id) },
            engine: TweakEngine(system: system.access()), historyStore: nil, store: StoreModel(backend: PretendStore([]))
        )
        await model.load()
        for tweak in model.tweaks { model.select("on", for: tweak, staged: true) }
        model.beginReview()
        await model.runReview()
        return try #require(model.review)
    }

    @Test func `the headline says how many changes went through`() async throws {
        #expect(try await review(failing: []).headline == "2 changes applied")
        #expect(try await review(failing: ["ShowStatusBar"]).headline == "1 applied, 1 didn't go through")
    }

    /// An administrator command that stops halfway has changed something, so
    /// "nothing was changed" could be wrong.
    @Test func `when every change fails, the headline doesn't promise that nothing changed`() async throws {
        #expect(try await review(failing: ["ShowStatusBar", "ShowPathbar"]).headline == "2 changes didn't go through")
    }
}
