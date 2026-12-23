import MacKitCore
import SwiftUI

extension TweakCategory {
    var symbol: String {
        switch self {
        case .finder: "folder"
        case .desktop: "menubar.dock.rectangle"
        case .dock: "dock.rectangle"
        case .missionControl: "rectangle.3.group"
        case .windows: "macwindow"
        case .appearance: "paintpalette"
        case .menuBar: "menubar.rectangle"
        case .sound: "speaker.wave.2"
        case .keyboard: "keyboard"
        case .trackpad: "hand.point.up.left"
        case .screenshots: "camera.viewfinder"
        case .apps: "square.grid.2x2"
        case .accessibility: "accessibility"
        case .power: "battery.75percent"
        case .sharing: "network"
        case .security: "lock.shield"
        case .updates: "arrow.triangle.2.circlepath"
        case .system: "power"
        }
    }
}

/// A grouped surface that holds rows, like a section in System Settings.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        let isHighContrast = contrast == .increased
        VStack(spacing: 0) {
            content
        }
        .background(Color.primary.opacity(isHighContrast ? 0.065 : 0.045), in: shape)
        .overlay { shape.strokeBorder(Color.primary.opacity(isHighContrast ? 0.28 : 0.06), lineWidth: 1) }
        .clipShape(shape)
    }
}

/// The hairline between two rows in a card.
struct RowDivider: View {
    var inset = Layout.cardInset

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Rectangle()
            .fill(.primary.opacity(contrast == .increased ? 0.22 : 0.08))
            .frame(height: 1)
            .padding(.leading, inset)
    }
}

/// A heading with its card of rows beneath it.
struct CardSection<Content: View>: View {
    let title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let title {
                Text(title)
                    .text(.heading)
                    .padding(.leading, Space.xs)
                    .accessibilityAddTraits(.isHeader)
            }
            Card { content }
        }
    }
}

/// One choice in a row of filters. Plain text until it's the chosen one.
struct Chip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: action) {
            Text(title)
                .text(.detail)
                .foregroundStyle(isSelected ? Color.primary : .quiet)
                .padding(.horizontal, Space.m)
                .frame(height: 26)
                .background(Color.primary.opacity(isSelected ? 0.09 : 0), in: .capsule)
                .overlay { Capsule().strokeBorder(.primary, lineWidth: isSelected && contrast == .increased ? 1 : 0) }
                .contentShape(.capsule)
        }
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// A row of chips under a page header. Scrolls sideways when it's long.
struct ChipBar<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.xxs) { content }
                .padding(.trailing, Space.l)
                // Room for the focus ring, which the scroll view would clip.
                .padding(Space.xxs)
        }
        .scrollIndicators(.never)
        .mask {
            HStack(spacing: 0) {
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: Space.l)
            }
        }
        .padding(-Space.xxs)
        .padding(.top, -Space.s)
    }
}

/// A spinner in the middle of a page whose content isn't ready yet.
struct PageLoading: View {
    let label: String

    var body: some View {
        ProgressView()
            .controlSize(.regular)
            .frame(maxWidth: .infinity, minHeight: 320)
            .accessibilityLabel(label)
    }
}

/// Scales down slightly while pressed, so a click is felt on mouse-down.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }
}

/// A small text button for secondary actions. Neutral, so the accent stays
/// reserved for the primary action and for pending changes.
struct QuietLinkStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .text(.detail)
            .foregroundStyle(isHovered || configuration.isPressed ? Color.primary : .quiet)
            .contentShape(.rect)
            .onHover { isHovered = $0 }
            .animation(Motion.fade, value: isHovered)
    }
}

/// The standard page: a centered column that scrolls under the toolbar.
struct Page<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Space.xl + Space.xs) {
                content
            }
            .frame(maxWidth: Layout.contentWidth, alignment: .leading)
            .padding(.horizontal, Layout.pageInset)
            .padding(.top, Space.s)
            .padding(.bottom, Space.xxxl)
            .frame(maxWidth: .infinity)
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
    }
}

/// The title at the top of a page, with one line under it when there is
/// something to say.
struct PageHeader<Accessory: View>: View {
    let title: String
    var note: Text?
    @ViewBuilder var accessory: Accessory

    var body: some View {
        HStack(alignment: .top, spacing: Space.l) {
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(title)
                    .text(.title)
                    .lineLimit(2)
                if let note {
                    note
                        .text(.body)
                        .foregroundStyle(.quiet)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.leading, Space.xs)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            accessory
        }
    }
}

extension PageHeader where Accessory == EmptyView {
    init(title: String, note: Text? = nil) {
        self.init(title: title, note: note) { EmptyView() }
    }
}

/// A centered message for a page that has nothing to show yet.
struct EmptyState: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: Space.xs) {
            Text(title)
                .text(.subtitle)
            Text(message)
                .text(.body)
                .foregroundStyle(.quiet)
                .frame(maxWidth: 340)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, Space.xxxl)
        .accessibilityElement(children: .combine)
    }
}

/// What went wrong with one thing, under that thing. The symbol carries the
/// color, so the words stay readable.
struct FailureText: View {
    let message: String

    init(_ message: String) { self.message = message }

    var body: some View {
        Text("\(Text(Image(systemName: "exclamationmark.triangle.fill")).foregroundStyle(.orange)) \(message)")
            .text(.detail)
            .foregroundStyle(.quiet)
            .accessibilityLabel(message)
    }
}

/// A round "…" button that opens a menu directly beneath itself.
///
/// SwiftUI's `Menu` reserves room for an indicator even when it's hidden,
/// which pushes the icon off center, and it places the menu loosely. This
/// draws the button itself and asks AppKit to open the menu from its
/// bottom-left corner.
struct MoreButton: View {
    struct Item {
        let title: String
        var isEnabled = true
        let action: () -> Void
    }

    let items: [Item]

    @Environment(\.colorSchemeContrast) private var contrast
    @State private var anchor = MenuAnchor()

    var body: some View {
        Button {
            anchor.show(items)
        } label: {
            Image(systemName: "ellipsis")
                .text(.heading)
                .foregroundStyle(.quiet)
                .frame(width: 28, height: 28)
                .background(.card, in: .circle)
                .overlay { Circle().strokeBorder(.primary.opacity(contrast == .increased ? 0.28 : 0.06)) }
                .contentShape(.circle)
        }
        .buttonStyle(PressableStyle())
        .background { MenuAnchorView(anchor: anchor) }
        .help("More")
        .accessibilityLabel("More")
    }
}

/// Holds the AppKit view a menu opens from.
@MainActor
private final class MenuAnchor {
    weak var view: NSView?
    private var handlers: [MenuHandler] = []

    func show(_ items: [MoreButton.Item]) {
        guard let view else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false
        handlers = items.map { MenuHandler(action: $0.action) }
        for (item, handler) in zip(items, handlers) {
            let entry = NSMenuItem(title: item.title, action: #selector(MenuHandler.run), keyEquivalent: "")
            entry.target = handler
            entry.isEnabled = item.isEnabled
            menu.addItem(entry)
        }
        // Just under the button, lined up with its left edge.
        let origin = NSPoint(x: 0, y: view.isFlipped ? view.bounds.maxY + 6 : -6)
        menu.popUp(positioning: nil, at: origin, in: view)
    }
}

private final class MenuHandler: NSObject {
    let action: () -> Void
    init(action: @escaping () -> Void) { self.action = action }
    @objc func run() { action() }
}

private struct MenuAnchorView: NSViewRepresentable {
    let anchor: MenuAnchor

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        anchor.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        anchor.view = view
    }
}
