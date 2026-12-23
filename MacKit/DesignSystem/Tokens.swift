import SwiftUI

// MacKit's visual language, in one place.
//
// The app should feel like part of macOS, only more considered:
//
// 1. Native controls. Switches and pop-up menus are the system's own, so
//    they look and behave the way every other Mac app has taught people.
// 2. Plain language first. A setting gets a sentence only when its name
//    can't say enough by itself. Keys and commands exist for people who want
//    them, one click away, never in view by default.
// 3. One calm surface. Settings sit in grouped cards on the window
//    background. Glass is reserved for the one control that floats.

/// The 4pt spacing scale.
enum Space {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 48
}

enum Radius {
    /// Grouped cards. Everything smaller is a capsule or the system's own.
    static let card: CGFloat = 12
}

enum Layout {
    /// The widest a page gets. Past this a switch drifts too far from its
    /// label to read as one row.
    static let contentWidth: CGFloat = 640
    static let pageInset: CGFloat = Space.xxl
    /// Horizontal padding inside a card.
    static let cardInset: CGFloat = 14
}

enum Motion {
    /// Press feedback. Fast, with a strong ease-out so it reads as instant.
    static let press = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.14)
    /// Small state changes: a mark appearing, a hover.
    static let state = Animation.spring(response: 0.26, dampingFraction: 1)
    /// A row opening, a surface arriving.
    static let surface = Animation.spring(response: 0.34, dampingFraction: 0.9)
    /// Used in place of movement when Reduce Motion is on.
    static let fade = Animation.easeOut(duration: 0.15)
}

/// The type scale: four sizes, two weights. Views pick a role and never a
/// size, and a symbol beside text takes the text's role.
enum TextRole {
    /// A page title, or the question a sheet asks.
    case title
    /// The one heading inside a page that outranks its groups.
    case subtitle
    /// A heading above a group of settings.
    case heading
    /// The name of a setting, a value, a sentence.
    case body
    /// Whatever supports the line above it.
    case detail
    /// The only monospaced role. Used for keys and commands, on request.
    case code

    var font: Font {
        switch self {
        case .title: .system(size: 22, weight: .semibold)
        case .subtitle: .system(size: 15, weight: .semibold)
        case .heading: .system(size: 13, weight: .semibold)
        case .body: .system(size: 13)
        case .detail: .system(size: 12)
        case .code: .system(size: 12, design: .monospaced)
        }
    }
}

extension View {
    /// Applies a role from MacKit's type scale.
    func text(_ role: TextRole) -> some View {
        font(role.font)
    }
}

extension ShapeStyle where Self == Color {
    /// Supporting text. The system's secondary color is about 4:1 on white,
    /// which is too faint at these sizes. This one is above 5:1.
    static var quiet: Color { Color.primary.opacity(0.7) }
    /// The fill of a grouped card.
    static var card: Color { Color.primary.opacity(0.045) }
    static var rowHover: Color { Color.primary.opacity(0.035) }
}
