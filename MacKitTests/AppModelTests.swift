import Foundation
import MacKitCore
import Synchronization
import Testing

@Suite struct AppModelTests {
    private let system = InMemorySystem()

    private func model(_ access: SystemAccess? = nil) -> AppModel {
        AppModel(
            tweaks: Catalog.tweaks(home: URL(filePath: "/Users/sample")),
            engine: TweakEngine(system: access ?? system.access()), historyStore: nil, store: StoreModel(backend: PretendStore([]))
        )
    }

    /// Restarting the Dock takes a moment, as it does on a real Mac.
    private struct SlowCommands: CommandRunning {
        let system: InMemorySystem
        func run(_ command: Command) async throws(SystemError) -> CommandOutput {
            if command.executable.hasSuffix("killall") { try? await Task.sleep(for: .milliseconds(60)) }
            return try await system.run(command)
        }
    }

    @Test func `a setting changed and changed straight back ends up where it was`() async throws {
        var access = system.access()
        access.commands = SlowCommands(system: system)
        let model = model(access)
        await model.load()
        let dock = try #require(model.tweak("dock.autohide"))
        #expect(model.state(of: dock) == .option("off"))

        model.select("on", for: dock)
        // The first write is now waiting for the Dock.
        #expect(await eventually { system.value(for: "autohide", in: .app("com.apple.dock")) == .bool(true) })
        model.select("off", for: dock)
        #expect(model.selectedOption(for: dock) == "off")

        #expect(await eventually { model.applying.isEmpty })
        #expect(model.state(of: dock) == .option("off"))
        #expect(system.value(for: "autohide", in: .app("com.apple.dock")) != .bool(true))
    }

    @Test func `nothing can be chosen before the Mac has been read`() async throws {
        let model = model()
        let dock = try #require(model.tweak("dock.autohide"))
        model.select("on", for: dock)
        model.select("on", for: dock, staged: true)
        #expect(model.applying.isEmpty)
        #expect(model.pending.isEmpty)
    }

    @Test func `settings are read again once Full Disk Access is given, and only then`() async throws {
        let isAllowed = Mutex(false)
        try system.set(.bool(true), for: "ShowFullURLInSmartSearchField", in: .app("com.apple.Safari"))
        var access = system.access()
        access.hasFullDiskAccess = { isAllowed.withLock { $0 } }
        let model = model(access)
        await model.load()
        let safari = try #require(model.tweaks.first { $0.requiresFullDiskAccess })
        #expect(model.isLocked(safari))
        #expect(model.state(of: safari) == .unknown)

        isAllowed.withLock { $0 = true }
        await model.refreshAfterAccessChange()
        #expect(!model.isLocked(safari))
        #expect(model.state(of: safari) != .unknown)

        // Coming back to MacKit without a change in access reads nothing.
        let commands = system.commandsRun.count
        await model.refreshAfterAccessChange()
        #expect(system.commandsRun.count == commands)
    }

    @Test func `a change made after an undo starts a new entry in History`() async throws {
        let model = model()
        await model.load()
        let dock = try #require(model.tweak("dock.autohide"))
        model.select("on", for: dock)
        #expect(await eventually { model.history.count == 1 && model.applying.isEmpty })

        model.beginUndo(of: model.history[0].entries, in: model.history[0])
        await model.runReview()
        model.review = nil
        model.select("on", for: dock)
        #expect(await eventually { model.applying.isEmpty })

        #expect(model.history.map(\.entries.count) == [1, 1])
        #expect(model.history[0].entries[0].revertedAt == nil)
        #expect(model.history[1].entries[0].revertedAt != nil)
    }
}
