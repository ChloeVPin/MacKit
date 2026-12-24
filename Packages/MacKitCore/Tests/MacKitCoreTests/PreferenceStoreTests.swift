import Foundation
import Testing
@testable import MacKitCore

/// Writes through the real preferences system, but only to a file in a
/// temporary folder. A domain can be a path, so nothing in `~/Library` is
/// touched.
@Suite struct PreferenceStoreTests {
    @Test func `a write to a locked file fails every time, not just the first`() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "mackit-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let domain = PreferenceDomain.app(folder.appending(path: "locked").path(percentEncoded: false))
        let file = folder.appending(path: "locked.plist").path(percentEncoded: false)
        defer {
            chflags(file, 0)
            try? FileManager.default.removeItem(at: folder)
        }

        let store = SystemPreferenceStore()
        try store.set(.int(1), for: "size", in: domain)
        try store.set(.int(2), for: "size", in: domain)
        try #require(chflags(file, UInt32(UF_IMMUTABLE)) == 0)

        for size in 3...5 {
            #expect(throws: SystemError.self) { try store.set(.int(size), for: "size", in: domain) }
        }
        #expect(throws: SystemError.self) { try store.set(nil, for: "size", in: domain) }
        #expect(store.value(for: "size", in: domain) == .int(2))

        try #require(chflags(file, 0) == 0)
        try store.set(.int(6), for: "size", in: domain)
        #expect(store.value(for: "size", in: domain) == .int(6))
    }

    @Test func `the file behind each kind of setting is known, and containers are left alone`() {
        func path(_ domain: PreferenceDomain) -> String? { domain.file?.path(percentEncoded: false) }
        #expect(path(.global)?.hasSuffix("/Library/Preferences/.GlobalPreferences.plist") == true)
        #expect(path(.app("com.apple.dock"))?.hasSuffix("/Library/Preferences/com.apple.dock.plist") == true)
        #expect(path(.currentHost("com.apple.screensaver"))?.contains(/\/ByHost\/com\.apple\.screensaver\.[0-9A-F-]{36}\.plist$/) == true)
        #expect(path(.app("com.apple.Safari")) == nil)
        #expect(path(.system("/Library/Preferences/com.apple.loginwindow")) == nil)
    }
}
