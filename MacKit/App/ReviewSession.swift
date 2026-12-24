import MacKitCore
import Observation
import SwiftUI

/// One trip through the review sheet: a plan, then its progress.
@Observable
final class ReviewSession: Identifiable {
    enum Kind {
        case apply
        /// Undoing entries of an earlier batch. `entryIDs` maps each tweak in
        /// the plan to the history entry it undoes.
        case undo(recordID: UUID, entryIDs: [Tweak.ID: UUID])

        var isUndo: Bool {
            if case .undo = self { true } else { false }
        }
    }

    enum Phase {
        case reviewing
        case running
        case finished
    }

    struct Row: Identifiable {
        let change: PlannedChange
        /// The value now, as shown to the user.
        let from: String
        /// The value after the change.
        let to: String

        var id: Tweak.ID { change.id }
    }

    let id = UUID()
    let kind: Kind
    private(set) var plan: ChangePlan
    private(set) var rows: [Row]
    var phase: Phase = .reviewing
    var progress: [Tweak.ID: ChangeProgress] = [:]

    init(kind: Kind, plan: ChangePlan, rows: [Row]) {
        self.kind = kind
        self.plan = plan
        self.rows = rows
    }

    /// Takes one change out of the plan before it runs. The last one stays:
    /// leaving that out is what Cancel is for.
    func remove(_ id: Tweak.ID) -> Bool {
        guard phase == .reviewing, rows.count > 1, rows.contains(where: { $0.id == id }) else { return false }
        plan = plan.removing(id)
        rows.removeAll { $0.id == id }
        return true
    }

    struct Group: Identifiable {
        /// What the changes wait for, or `nil` for the ones that failed.
        let effect: Effect?
        let rows: [Row]

        var id: Effect? { effect }
    }

    /// The rows, split by what has to happen before each change shows. Once
    /// everything has run, the changes that failed come first, so they aren't
    /// lost in a long list.
    var groups: [Group] {
        let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0) })
        let failed = phase == .finished ? rows.filter { didFail($0.id) } : []
        let others = plan.groups.map { group in
            Group(effect: group.effect, rows: group.changes.compactMap { byID[$0.id] }.filter { row in !failed.contains { $0.id == row.id } })
        }
        return ([Group(effect: nil, rows: failed)] + others).filter { !$0.rows.isEmpty }
    }

    var appliedCount: Int {
        progress.values.count { $0 == .finished(.applied) }
    }

    var failedCount: Int {
        rows.count { didFail($0.id) }
    }

    var headline: String {
        func changes(_ count: Int) -> String { "\(count) \(count == 1 ? "change" : "changes")" }
        switch phase {
        case .reviewing:
            return "\(kind.isUndo ? "Undo" : "Apply") \(changes(rows.count))?"
        case .running:
            return kind.isUndo ? "Undoing…" : "Applying…"
        case .finished:
            let verb = kind.isUndo ? "undone" : "applied"
            if failedCount == 0 { return "\(changes(appliedCount)) \(verb)" }
            // Never "nothing was changed": an administrator command can stop
            // halfway, and what it did until then stays.
            if appliedCount == 0 { return "\(changes(failedCount)) didn't go through" }
            return "\(appliedCount) \(verb), \(failedCount) didn't go through"
        }
    }

    private func didFail(_ id: Tweak.ID) -> Bool {
        if case .finished(.failed) = progress[id] { true } else { false }
    }
}
