// Draws the image GitHub shows when the repository is shared. The lettering
// is Allo by Josh Puckett (SIL Open Font License, see Brand/Allo/OFL.txt).
// The app itself uses system fonts only.
// Run from the repository root:
//
//     swift Tools/make-brand.swift
//
import AppKit
import CoreText

for name in ["Allo-Bold", "Allo-Regular"] {
    let url = URL(filePath: "Brand/Allo/\(name).otf") as CFURL
    guard CTFontManagerRegisterFontsForURL(url, .process, nil) else { fatalError("Couldn't load \(name)") }
}
func allo(_ name: String, _ size: CGFloat) -> NSFont { NSFont(name: name, size: size)! }

let icon = NSImage(contentsOfFile: "MacKit/Assets.xcassets/AppIcon.appiconset/icon_512x512@2x.png")!

func image(width: Int, height: Int, draw: () -> Void) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.current?.flushGraphics()
    return rep.representation(using: .png, properties: [:])!
}

func text(_ string: String, _ font: NSFont, _ color: NSColor, kern: CGFloat = 0) -> NSAttributedString {
    NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .kern: kern])
}

/// Draws a line in the middle of the page, standing on `baseline`.
func draw(_ line: NSAttributedString, baseline: CGFloat) {
    let font = line.attribute(.font, at: 0, effectiveRange: nil) as! NSFont
    line.draw(at: NSPoint(x: (1280 - line.size().width) / 2, y: baseline + font.descender))
}

let social = image(width: 1280, height: 640) {
    NSColor(srgbRed: 0.980, green: 0.976, blue: 0.969, alpha: 1).setFill()
    NSRect(x: 0, y: 0, width: 1280, height: 640).fill()
    // The icon has a clear margin of about a tenth, so it's drawn larger to
    // look 176 points wide.
    icon.draw(in: NSRect(x: 640 - 110, y: 420 - 110, width: 220, height: 220))
    draw(text("MacKit", allo("Allo-Bold", 74), NSColor(white: 0.1, alpha: 1), kern: -1.5), baseline: 210)
    draw(text("Mac settings with plain names and undo.", allo("Allo-Regular", 32), NSColor(white: 0.42, alpha: 1)), baseline: 138)
}
try social.write(to: URL(filePath: "Docs/social.png"))
print("Wrote Docs/social.png")
