import MacKitCore
import SwiftUI

/// The mark on a setting that waits for review instead of being saved as it's
/// changed. The line under a page's title says what it means.
enum WaitMark {
    static var image: Text { Text(Image(systemName: "clock")) }
}

/// One setting in a card: its name, a sentence if the name needs one, and a
/// native control. Pointing at a row brings up the button for its own page.
struct TweakRow: View {
    enum Style {
        /// A row among others.
        case list
        /// The single row at the top of a detail page.
        case detail
    }

    let tweak: Tweak
    var style: Style = .list

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @FocusState private var isInfoFocused: Bool

    var body: some View {
        let isPending = model.isPending(tweak)

        HStack(alignment: .center, spacing: Space.m) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: Space.xs + 2) {
                    title(isPending: isPending)
                    if style == .list { infoButton }
                }
                if !tweak.summary.isEmpty {
                    Text(tweak.summary)
                        .text(.detail)
                        .foregroundStyle(.quiet)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)

            if isPending {
                Button {
                    model.clearPending(tweak)
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .text(.detail)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 22, height: 22)
                        .contentShape(.circle)
                }
                .buttonStyle(PressableStyle())
                .help("Discard this change")
                .accessibilityLabel("Discard change to \(tweak.title)")
                .transition(.opacity)
            }

            control
                .disabled(!model.isLoaded || model.isLocked(tweak))
        }
        .padding(.horizontal, Layout.cardInset)
        .padding(.vertical, Space.s + 2)
        .frame(minHeight: 42)
        .contentShape(.rect)
        .onHover { isHovered = $0 }
        .animation(reduceMotion ? Motion.fade : Motion.state, value: isPending)
        .contextMenu {
            if style == .list {
                Button("Show Details") { model.open(tweak) }
            }
            if isPending {
                Button("Discard This Change") { model.clearPending(tweak) }
            }
            if let stock = tweak.stockOption, tweak.hasDefault, model.selectedOption(for: tweak) != stock.id {
                Button("Reset to Default (\(stock.label))") {
                    model.select(tweak.stockOptionID, for: tweak)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Show Details") { model.open(tweak) }
    }

    /// The name, with the mark after its last word so it wraps with it.
    private func title(isPending: Bool) -> some View {
        let waits = style == .list && (isPending || !tweak.appliesInstantly)
        let mark = WaitMark.image.font(TextRole.detail.font).foregroundStyle(isPending ? Color.accentColor : .quiet)
        return Text(waits ? "\(tweak.title) \(mark)" : "\(tweak.title)")
            .text(style == .detail ? .heading : .body)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
            .help(waits ? waitText(isPending: isPending) : "")
            .accessibilityLabel(waits ? "\(tweak.title). \(waitText(isPending: isPending))" : tweak.title)
    }

    private func waitText(isPending: Bool) -> String {
        let text = isPending ? "Waiting for review." : "Waits for review."
        return tweak.requiresAdministrator ? text + " Needs an administrator password." : text
    }

    private var infoButton: some View {
        Button {
            model.open(tweak)
        } label: {
            Image(systemName: "info.circle")
                .text(.body)
                // Clear, not hidden: a hidden button is gone for VoiceOver
                // and the keyboard too.
                .foregroundStyle(isHovered || isInfoFocused ? Color.quiet : .clear)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .focused($isInfoFocused)
        .help("Show details")
        .accessibilityLabel("Details for \(tweak.title)")
    }

    private var accessibilityHintText: String {
        var parts = tweak.summary.isEmpty ? [] : [tweak.summary]
        if tweak.requiresAdministrator { parts.append("Needs an administrator password.") }
        if let caution = tweak.caution { parts.append(caution) }
        return parts.joined(separator: " ")
    }

    @ViewBuilder private var control: some View {
        if case .number(let input)? = tweak.input {
            NumberControl(tweak: tweak, input: input, hint: accessibilityHintText)
        } else if case .text(let input)? = tweak.input {
            TextControl(tweak: tweak, input: input, hint: accessibilityHintText)
        } else if tweak.isToggle {
            HStack(spacing: Space.s) {
                // A switch can only look on or off, so anything else is said.
                if model.isLoaded, model.selectedOption(for: tweak) == nil {
                    Text(model.label(for: model.state(of: tweak), of: tweak))
                        .text(.detail)
                        .foregroundStyle(.quiet)
                        .fixedSize()
                }
                Toggle(tweak.title, isOn: Binding(
                    get: { model.selectedOption(for: tweak) == TweakOption.on.id },
                    set: { model.select($0 ? TweakOption.on.id : TweakOption.off.id, for: tweak) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
                .accessibilityHint(accessibilityHintText)
            }
        } else {
            let selection = model.selectedOption(for: tweak)
            Picker(tweak.title, selection: Binding(
                get: { selection ?? Self.customTag },
                set: { if $0 != Self.customTag { model.select($0, for: tweak) } }
            )) {
                if selection == nil {
                    // The Mac holds a value that isn't one of MacKit's options.
                    Text(model.label(for: model.state(of: tweak), of: tweak)).tag(Self.customTag)
                    Divider()
                }
                ForEach(tweak.options) { option in
                    Text(option.label).tag(option.id)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .accessibilityHint(accessibilityHintText)
            // As wide as its value needs, up to a limit. Past that the menu
            // truncates instead of running over the setting's name.
            .frame(maxWidth: 190, alignment: .trailing)
            .fixedSize(horizontal: true, vertical: false)
        }
    }

    private static let customTag = "__custom"
}

/// A slider with its value beside it.
private struct NumberControl: View {
    let tweak: Tweak
    let input: NumberInput
    let hint: String

    @Environment(AppModel.self) private var model
    @State private var thumb = SliderThumb()

    var body: some View {
        let stored = model.number(for: tweak, input)
        let shown = thumb.position.map(input.snapped) ?? stored
        HStack(spacing: Space.s) {
            // No `step`: SwiftUI draws a tick for every step, which turns a
            // fine-grained slider into a comb. The model snaps instead.
            Slider(
                value: Binding(
                    get: { thumb.position ?? stored },
                    set: { choose(thumb.move(to: $0, from: stored, input)) }
                ),
                in: input.range,
                onEditingChanged: { isDragging in
                    if isDragging { thumb.grab() } else { choose(thumb.letGo(from: stored, input)) }
                }
            )
            .onChange(of: stored) { thumb.settle() }
            .frame(width: 130)
            .accessibilityLabel(tweak.title)
            .accessibilityValue(input.label(for: shown))
            .accessibilityHint(hint)

            // No digit animation: while dragging, the numbers change faster
            // than a transition can finish and smear into each other.
            Text(input.label(for: shown))
                .text(.detail)
                .monospacedDigit()
                .foregroundStyle(.quiet)
                .frame(width: 52, alignment: .trailing)
                .accessibilityHidden(true)
        }
    }

    private func choose(_ value: Double?) {
        if let value { model.setNumber(value, for: tweak, input) }
    }
}

/// Where a slider's thumb is, and when its value counts as chosen.
///
/// A drag is one change, made when the thumb is let go. Otherwise resting
/// halfway would write that value, and restart the Dock under the pointer.
/// Arrow keys and VoiceOver move the thumb without a drag, so there every
/// step counts.
struct SliderThumb {
    /// Where the thumb is, until the setting has caught up with it. The
    /// setting only takes stepped values, and feeding those straight back to
    /// the slider makes the thumb jump from step to step behind the pointer.
    private(set) var position: Double?
    private var isHeld = false

    mutating func grab() { isHeld = true }

    /// Moves the thumb. Returns the value to choose, if it's time to.
    mutating func move(to new: Double, from stored: Double, _ input: NumberInput) -> Double? {
        let previous = position.map(input.snapped) ?? stored
        position = new
        return isHeld || input.snapped(new) == previous ? nil : new
    }

    /// Ends a drag. Returns the value to choose, if it's a different one.
    mutating func letGo(from stored: Double, _ input: NumberInput) -> Double? {
        defer { (position, isHeld) = (nil, false) }
        return position.flatMap { input.snapped($0) == stored ? nil : $0 }
    }

    /// The setting has a new value, so the thumb belongs there.
    mutating func settle() {
        if !isHeld { position = nil }
    }
}

/// A text field that marks a change as you type.
private struct TextControl: View {
    let tweak: Tweak
    let input: TextInput
    let hint: String

    @Environment(AppModel.self) private var model
    @State private var draft = ""

    var body: some View {
        let current = model.text(for: tweak)
        TextField(input.placeholder, text: $draft)
            .textFieldStyle(.roundedBorder)
            .frame(width: 200)
            .accessibilityLabel(tweak.title)
            .accessibilityHint(hint)
            .onAppear { draft = current }
            .onChange(of: draft) { _, typed in
                let cleaned = input.cleaned(typed)
                if cleaned != typed { draft = cleaned }
                if cleaned != model.text(for: tweak) { model.setText(cleaned, for: tweak, input) }
            }
            // Undo, Discard, and Reset change the value from outside.
            .onChange(of: current) { _, value in
                if value != draft, !(value.isEmpty && !tweak.hasDefault) { draft = value }
            }
    }
}

/// Tweaks grouped under their section headings, each group in a card.
struct TweakSections: View {
    let tweaks: [Tweak]
    /// Shown above each section name, for lists that mix categories.
    var showsCategory = false

    var body: some View {
        ForEach(groups, id: \.id) { group in
            CardSection(title: group.title) {
                ForEach(Array(group.tweaks.enumerated()), id: \.element.id) { index, tweak in
                    if index > 0 { RowDivider() }
                    TweakRow(tweak: tweak)
                }
            }
        }
    }

    private struct Group {
        let id: String
        let title: String
        var tweaks: [Tweak]
    }

    /// Tweaks grouped by category and section, preserving the rank of the
    /// first matching setting in each group.
    private var groups: [Group] {
        var groups: [Group] = []
        var indexByID: [String: Int] = [:]
        for tweak in tweaks {
            let id = "\(tweak.category.rawValue)/\(tweak.section)"
            if let existing = indexByID[id] {
                groups[existing].tweaks.append(tweak)
            } else {
                let title = showsCategory ? ChangeWording.location(category: tweak.category, section: tweak.section) : tweak.section
                indexByID[id] = groups.count
                groups.append(Group(id: id, title: title, tweaks: [tweak]))
            }
        }
        return groups
    }
}
