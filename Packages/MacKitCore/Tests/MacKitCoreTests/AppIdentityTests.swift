import Foundation
import Testing
@testable import MacKitCore

/// Preferences named by a path live in that file, so these tests use a
/// scratch folder and never touch the real ones.
@Suite struct AppIdentityTests {
    private let root = FileManager.default.temporaryDirectory.appending(path: "MacKitIdentity-\(UUID().uuidString)", directoryHint: .isDirectory)

    private func domain(_ name: String) throws -> String {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root.appending(path: name).path(percentEncoded: false)
    }

    @Test func `settings carry over to the new identifier once`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let (old, new) = (try domain("old"), try domain("new"))
        let defaults = try #require(UserDefaults(suiteName: new))
        defaults.setPersistentDomain(["NSWindow Frame main": "10 20 1120 720", "kept": "old", "sizes": [1, 2]], forName: old)
        defaults.set("new", forKey: "kept")

        AppIdentity.carryOver(from: old, to: new, defaults: defaults, caches: root)
        #expect(defaults.string(forKey: "NSWindow Frame main") == "10 20 1120 720")
        #expect(defaults.array(forKey: "sizes") as? [Int] == [1, 2])
        #expect(defaults.string(forKey: "kept") == "new", "a value the new version saved wins")
        #expect(defaults.persistentDomain(forName: old)?["kept"] as? String == "old", "the old settings stay for an older version")

        // A second launch leaves later changes alone.
        defaults.removeObject(forKey: "NSWindow Frame main")
        AppIdentity.carryOver(from: old, to: new, defaults: defaults, caches: root)
        #expect(defaults.string(forKey: "NSWindow Frame main") == nil)
    }

    @Test func `the store's cache folder is moved, and never over a newer one`() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let files = FileManager.default
        let defaults = try #require(UserDefaults(suiteName: try domain("prefs")))
        let list = { AppIdentity.storeCache(for: $0, in: root).appending(path: "apps.json") }
        try files.createDirectory(at: AppIdentity.storeCache(for: "old-id", in: root), withIntermediateDirectories: true)
        try Data("old".utf8).write(to: list("old-id"))

        AppIdentity.carryOver(from: "old-id", to: "new-id", defaults: defaults, caches: root)
        #expect(try String(contentsOf: list("new-id"), encoding: .utf8) == "old")
        #expect(!files.fileExists(atPath: list("old-id").path(percentEncoded: false)))

        try files.createDirectory(at: AppIdentity.storeCache(for: "old-id", in: root), withIntermediateDirectories: true)
        try Data("older".utf8).write(to: list("old-id"))
        AppIdentity.carryOver(from: "old-id", to: "new-id", defaults: defaults, caches: root)
        #expect(try String(contentsOf: list("new-id"), encoding: .utf8) == "old")
    }

    @Test func `undo records stay where 0_1_1 wrote them`() {
        let file = HistoryStore.standard().fileURL
        #expect(file == URL.applicationSupportDirectory.appending(path: "MacKit/history.json"))
        #expect(!file.path(percentEncoded: false).contains(AppIdentity.earlier))
    }

    @Test func `the app is built with the identifier the code expects`() throws {
        var repository = URL(filePath: #filePath)
        for _ in 0..<5 { repository.deleteLastPathComponent() }
        let project = try String(contentsOf: repository.appending(path: "MacKit.xcodeproj/project.pbxproj"), encoding: .utf8)
        let identifiers = project.matches(of: /PRODUCT_BUNDLE_IDENTIFIER = (.+);/).map { String($0.output.1) }
            .filter { $0 != "\(AppIdentity.current).tests" }
        #expect(identifiers == [AppIdentity.current, AppIdentity.current])
    }
}
