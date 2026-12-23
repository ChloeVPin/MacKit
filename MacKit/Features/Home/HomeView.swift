import MacKitCore
import SwiftUI

/// The first screen: this Mac, and a few good places to start.
struct HomeView: View {
    @Environment(AppModel.self) private var model

    private let columns = [GridItem(.adaptive(minimum: 280), spacing: Space.m, alignment: .top)]

    var body: some View {
        Page {
            thisMac

            VStack(alignment: .leading, spacing: Space.m) {
                VStack(alignment: .leading, spacing: Space.xxs) {
                    Text("Quick Setups")
                        .text(.subtitle)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pick a starting point. Nothing changes until you review it.")
                        .text(.body)
                        .foregroundStyle(.quiet)
                }
                .padding(.leading, Space.xs)

                LazyVGrid(columns: columns, spacing: Space.m) {
                    ForEach(QuickSetup.all) { setup in
                        SetupCard(setup: setup)
                    }
                }
            }
        }
    }

    private var thisMac: some View {
        HStack(alignment: .center, spacing: Space.l) {
            Image(nsImage: NSImage(named: NSImage.computerName) ?? NSImage())
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Space.xs) {
                Text(model.machine?.model ?? "Your Mac")
                    .text(.title)
                    .lineLimit(1)
                Group {
                    Text(specs)
                    Text(summary)
                }
                .text(.body)
                .foregroundStyle(.quiet)
            }
            .contentTransition(.opacity)
            .animation(Motion.fade, value: model.machine)
            .animation(Motion.fade, value: model.customizedCount)
            .accessibilityElement(children: .combine)
        }
    }

    private var specs: String {
        guard let machine = model.machine else { return " " }
        return [machine.chip, machine.memory, "macOS \(machine.systemVersion)"]
            .filter { !$0.isEmpty }
            .joined(separator: "  ·  ")
    }

    private var summary: String {
        guard model.isLoaded else { return "Reading settings…" }
        let count = model.customizedCount
        if count == 0 { return "All \(model.tweaks.count) settings at their defaults" }
        return "\(count) of \(model.tweaks.count) settings customized"
    }
}

/// One quick setup: what it's for, and a single click to select it.
private struct SetupCard: View {
    let setup: QuickSetup

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @State private var isHovered = false

    var body: some View {
        let status = model.status(of: setup)
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        let restingBorder = contrast == .increased ? 0.28 : 0.06

        Button {
            withAnimation(reduceMotion ? Motion.fade : Motion.state) { model.toggle(setup) }
        } label: {
            VStack(alignment: .leading, spacing: Space.xs) {
                HStack(alignment: .firstTextBaseline) {
                    Text(setup.title)
                        .text(.heading)
                        .foregroundStyle(.primary)
                    Spacer()
                    if model.isLoaded {
                        statusLabel(status)
                            .text(.detail)
                            .foregroundStyle(.quiet)
                    }
                }
                Text(setup.summary)
                    .text(.detail)
                    .foregroundStyle(.quiet)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
            }
            .padding(Layout.cardInset)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isSelected(status) ? AnyShapeStyle(Color.accentColor.opacity(0.1)) : AnyShapeStyle(.card), in: shape)
            .overlay {
                shape.strokeBorder(
                    isSelected(status)
                        ? AnyShapeStyle(Color.accentColor.opacity(0.55))
                        : AnyShapeStyle(Color.primary.opacity(isHovered ? max(restingBorder, 0.14) : restingBorder)),
                    lineWidth: isSelected(status) ? 1.5 : 1
                )
            }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        // Until the Mac has been read, every setting looks unset, so the
        // counts would be wrong and a click could select settings that are
        // already in place.
        .disabled(status == .alreadySet || !model.isLoaded)
        .onHover { isHovered = $0 }
        .animation(Motion.fade, value: isHovered)
        .accessibilityLabel("\(setup.title). \(setup.summary)")
        .accessibilityValue(model.isLoaded ? accessibilityValue(status) : "")
    }

    private func isSelected(_ status: AppModel.SetupStatus) -> Bool {
        if case .selected = status { true } else { false }
    }

    @ViewBuilder
    private func statusLabel(_ status: AppModel.SetupStatus) -> some View {
        switch status {
        case .alreadySet:
            Text("Already set")
        case .selected(let changes):
            Text("\(Text(Image(systemName: "checkmark.circle.fill")).foregroundStyle(Color.accentColor)) \(Self.changes(changes))")
        case .available(let changes):
            Text(Self.changes(changes))
        }
    }

    private func accessibilityValue(_ status: AppModel.SetupStatus) -> String {
        switch status {
        case .alreadySet: "Already set"
        case .selected(let changes): "Selected, \(Self.changes(changes))"
        case .available(let changes): Self.changes(changes)
        }
    }

    private static func changes(_ count: Int) -> String {
        "\(count) \(count == 1 ? "change" : "changes")"
    }
}
