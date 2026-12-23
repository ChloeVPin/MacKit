import Foundation
import Synchronization
import Testing
@testable import MacKitCore

/// Some preference files are guarded by a macOS permission of their own.
/// Reading one makes macOS ask the user, and the read waits for the answer,
/// so MacKit would sit on "Reading settings…" until then.
///
/// The names come from the sandbox policy in the macOS 27.4 kernel, which
/// sorts files under `~/Library/Preferences` into protected classes. Having
/// no folder in `~/Library/Containers` doesn't make an app safe to read.
@Suite struct GuardedPreferencesTests {
    /// Media library (Music, TV) and Contacts. Whether Full Disk Access
    /// covers these without a question isn't known, so they're never read.
    static let ownPermission: Set<String> = ["com.apple.music", "com.apple.tv", "com.apple.addressbook"]

    /// Messages, Mail, Home, Accessibility, input sources, and Private Relay.
    /// Only for an app with Full Disk Access.
    static let fullDiskAccess: Set<String> = [
        "com.apple.mobilesms", "com.apple.mobilesms.ckdndlist", "com.apple.madrid", "com.apple.messages.pinning",
        "com.apple.mail-shared", "com.apple.homed", "com.apple.homed.notbackedup", "com.apple.universalaccess",
        "com.apple.inputsources", "com.apple.networkserviceproxy",
    ]

    @Test func `launch never reads preferences macOS asks about`() async {
        let tweaks = Catalog.tweaks(home: URL(filePath: "/Users/sample"))
        #expect(await guardedReads(of: tweaks, hasFullDiskAccess: false) == [])
        #expect(await guardedReads(of: tweaks, hasFullDiskAccess: true) == [])
    }

    @Test(arguments: ownPermission.union(fullDiskAccess).subtracting(["com.apple.mobilesms", "com.apple.universalaccess"]).sorted())
    func `a setting in a guarded file is caught`(domain: String) async {
        for location in [PreferenceDomain.app(domain), .currentHost(domain)] {
            let tweak = Tweak.toggle("test.guarded", "Guarded", "", in: .apps, "Test", location, "key", stock: true)
            #expect(await guardedReads(of: [tweak], hasFullDiskAccess: false) == [domain])
        }
    }

    /// The guarded preferences that reading `tweaks`, as launch does, touches.
    private func guardedReads(of tweaks: [Tweak], hasFullDiskAccess: Bool) async -> Set<String> {
        let system = InMemorySystem(tweaks: tweaks)
        let preferences = RecordingPreferences()
        var access = system.access()
        access.preferences = preferences
        access.hasFullDiskAccess = { hasFullDiskAccess }
        _ = await TweakEngine(system: access).states(of: tweaks)

        let guarded = hasFullDiskAccess ? Self.ownPermission : Self.ownPermission.union(Self.fullDiskAccess)
        let words = system.commandsRun.flatMap { [$0.executable] + $0.arguments }
        let named = words.map { URL(filePath: $0).lastPathComponent.lowercased().trimmingSuffix(".plist") }
        return preferences.domains.union(named).intersection(guarded)
    }
}

/// Has no values, and remembers which domains were asked for.
private final class RecordingPreferences: PreferenceStoring {
    private let read = Mutex<Set<String>>([])

    /// Lowercased, because the file system ignores case.
    var domains: Set<String> { read.withLock { $0 } }

    func value(for key: String, path: [String], in domain: PreferenceDomain) -> PreferenceValue? {
        let name: String? = switch domain {
        case .app(let identifier), .currentHost(let identifier): identifier
        case .system(let path): URL(filePath: path).lastPathComponent
        case .global, .currentHostGlobal: nil
        }
        if let name { read.withLock { _ = $0.insert(name.lowercased()) } }
        return nil
    }

    func set(_ value: PreferenceValue?, for key: String, path: [String], in domain: PreferenceDomain) throws(SystemError) {
        throw .preferenceWriteFailed(domain: domain.commandLineName, key: key)
    }
}
