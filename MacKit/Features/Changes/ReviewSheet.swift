import MacKitCore
import SwiftUI

/// The last stop before anything is written: every change in plain words,
/// what happens afterward, and the commands for anyone who asks.
struct ReviewSheet: View {
    let session: ReviewSession

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsCommands = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding([.horizontal, .top], Space.xl)
                .padding(.bottom, Space.l)

            // Everything about the changes scrolls together, so a long list
            // or a long warning never pushes the buttons off the screen.
            ViewThatFits(in: .vertical) {
                changeList
                VStack(spacing: 0) {
                    RowDivider(inset: 0)
                    ScrollView { changeList.padding(.vertical, Space.m) }
                    RowDivider(inset: 0)
                }
            }
            .frame(maxHeight: 330)

            footer
                .padding(Space.xl)
        }
        .frame(width: 520)
        .interactiveDismissDisabled(session.phase == .running)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            if session.phase == .finished {
                let succeeded = session.failedCount == 0
                Image(systemName: succeeded ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .text(.title)
                    .foregroundStyle(succeeded ? .green : .orange)
                    .symbolEffect(.bounce, options: .nonRepeating, isActive: !reduceMotion)
                    .transition(reduceMotion ? AnyTransition.opacity : .scale(scale: 0.5).combined(with: .opacity))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(headline)
                    .text(.title)
                Text(subhead)
                    .text(.body)
                    .foregroundStyle(.quiet)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentTransition(.opacity)
        }
    }

    private var headline: String {
        let count = session.rows.count
        let noun = count == 1 ? "change" : "changes"
        switch session.phase {
        case .reviewing:
            return session.kind.isUndo ? "Undo \(count) \(noun)?" : "Apply \(count) \(noun)?"
        case .running:
            return session.kind.isUndo ? "Undoing…" : "Applying…"
        case .finished:
            let applied = session.appliedCount
            let failed = session.failedCount
            let verb = session.kind.isUndo ? "undone" : "applied"
            if failed == 0 { return "\(applied) \(applied == 1 ? "change" : "changes") \(verb)" }
            if applied == 0 { return "Nothing was changed" }
            return "\(applied) \(verb), \(failed) didn't go through"
        }
    }

    private var subhead: String {
        switch session.phase {
        case .reviewing:
            [
                session.kind.isUndo ? "Each setting goes back to what it was before." : "Nothing changes until you click Apply.",
                session.plan.privilegedChangeCount > 0 ? "Then macOS asks for an administrator password." : nil,
            ].compactMap(\.self).joined(separator: " ")
        case .running:
            "This only takes a moment."
        case .finished:
            if session.failedCount > 0 {
                "What went wrong is under each one."
            } else if session.kind.isUndo {
                "Everything is back the way it was."
            } else {
                "You can undo any of these in History."
            }
        }
    }

    // MARK: Changes

    private var changeList: some View {
        LazyVStack(alignment: .leading, spacing: Space.l) {
            ForEach(session.groups) { group in
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(group.effect?.moment ?? "Didn't go through")
                        .text(.heading)
                        .accessibilityAddTraits(.isHeader)
                    if group.effect == .restarts(.finder) {
                        Text("Any copying or moving under way in Finder stops.")
                            .text(.detail)
                            .foregroundStyle(.quiet)
                    }
                    ForEach(group.rows) { row in
                        if row.id != group.rows.first?.id { RowDivider(inset: 0) }
                        ReviewRow(
                            row: row,
                            progress: session.progress[row.id],
                            showsCommands: showsCommands,
                            remove: session.phase == .reviewing && session.rows.count > 1 ? { remove(row) } : nil
                        )
                    }
                }
            }
        }
        .padding(.horizontal, Space.xl)
        .padding(.vertical, 1)
    }

    private func remove(_ row: ReviewSession.Row) {
        withAnimation(reduceMotion ? Motion.fade : Motion.state) { model.removeFromReview(row.id) }
    }

    // MARK: Footer

    private var footer: some View {
        HStack(spacing: Space.s) {
            if session.phase == .reviewing {
                Button(showsCommands ? "Hide Commands" : "Show Commands") {
                    withAnimation(reduceMotion ? Motion.fade : Motion.surface) { showsCommands.toggle() }
                }
                .buttonStyle(QuietLinkStyle())
                .help("Show the Terminal command behind each change")
            }
            Spacer()
            switch session.phase {
            case .reviewing, .running:
                Button("Cancel", role: .cancel) {
                    model.review = nil
                }
                .keyboardShortcut(.cancelAction)
                .disabled(session.phase == .running)

                Button {
                    Task { await model.runReview() }
                } label: {
                    Text(session.kind.isUndo ? "Undo" : "Apply")
                        .frame(minWidth: 64)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(session.phase == .running)

            case .finished:
                Button {
                    model.review = nil
                } label: {
                    Text("Done")
                        .frame(minWidth: 64)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                // Escape closes the finished sheet too, as it does before
                // anything runs. A button can hold only one shortcut, so this
                // one is invisible.
                .background {
                    Button("Close") { model.review = nil }
                        .keyboardShortcut(.cancelAction)
                        .opacity(0)
                        .focusable(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .controlSize(.large)
    }
}

private struct ReviewRow: View {
    let row: ReviewSession.Row
    let progress: ChangeProgress?
    let showsCommands: Bool
    /// Takes the change out of the review. `nil` once there's nothing to
    /// take out.
    let remove: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xs) {
                // Side by side when both fit on a line, and the values under
                // the name when they don't.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.l) {
                        name.fixedSize()
                        Spacer(minLength: 0)
                        values.fixedSize()
                    }
                    VStack(alignment: .leading, spacing: Space.xs) {
                        name
                        values
                    }
                }
                notes
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
                .frame(width: 20)
        }
        .padding(.vertical, Space.s)
        .accessibilityElement(children: .contain)
    }

    private var name: some View {
        let tweak = row.change.tweak
        return VStack(alignment: .leading, spacing: 2) {
            Text(tweak.title)
                .text(.body)
                .fixedSize(horizontal: false, vertical: true)
            Text(ChangeWording.location(category: tweak.category, section: tweak.section))
                .text(.detail)
                .foregroundStyle(.quiet)
        }
        .accessibilityElement(children: .combine)
    }

    /// What it is now, and what it will be.
    private var values: some View {
        let arrow = Text(Image(systemName: "arrow.right")).font(TextRole.detail.font)
        return Text("\(Text("\(row.from) \(arrow)").foregroundStyle(.quiet)) \(row.to)")
            .text(.body)
            .accessibilityLabel("From \(row.from) to \(row.to)")
    }

    @ViewBuilder private var notes: some View {
        let tweak = row.change.tweak
        if case .finished(.failed(let error)) = progress {
            FailureText(error.explanation)
                .fixedSize(horizontal: false, vertical: true)
        } else if progress == nil, let caution = tweak.caution, row.change.target != .option(tweak.stockOptionID) {
            // A warning matters when moving away from how macOS ships, not
            // when putting it back.
            Text("\(Image(systemName: "exclamationmark.triangle")) \(caution)")
                .text(.detail)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Caution. \(caution)")
        }
        if showsCommands {
            ForEach(row.change.operations, id: \.self) { operation in
                Text(operation.commandText)
                    .text(.code)
                    .foregroundStyle(.quiet)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private var trailing: some View {
        switch progress {
        case nil:
            if let remove {
                Button(action: remove) {
                    Image(systemName: "minus.circle")
                        .text(.body)
                        .foregroundStyle(.quiet)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .help("Leave this change out")
                .accessibilityLabel("Leave out \(row.change.tweak.title)")
            }
        case .running:
            ProgressView()
                .controlSize(.small)
        case .finished(.applied):
            Image(systemName: "checkmark")
                .text(.heading)
                .foregroundStyle(.green)
                .transition(reduceMotion ? AnyTransition.opacity : .scale(scale: 0.85).combined(with: .opacity))
                .accessibilityLabel("Done")
        case .finished(.failed):
            // The reason under the row carries the symbol.
            Color.clear.frame(height: 1)
                .accessibilityHidden(true)
        }
    }
}

extension Effect {
    /// The heading over the changes that share this effect.
    fileprivate var moment: String {
        switch self {
        case .immediate: "Right away"
        case .restarts(let target): target.displayName.prefix(1).capitalized + target.displayName.dropFirst() + " restarts"
        case .appRelaunch: "The next time each app opens"
        case .logout: "After you log out and back in"
        case .nextStartup, .restart: "After this Mac restarts"
        }
    }
}
