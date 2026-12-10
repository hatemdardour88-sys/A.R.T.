import AppKit
import Foundation

struct IconTheme {
    let name: String
    let accent: String
}

extension NSColor {
    convenience init(hex: String) {
        let value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var number: UInt64 = 0
        Scanner(string: value).scanHexInt64(&number)
        self.init(
            calibratedRed: CGFloat((number >> 16) & 0xFF) / 255,
            green: CGFloat((number >> 8) & 0xFF) / 255,
            blue: CGFloat(number & 0xFF) / 255,
            alpha: 1
        )
    }
}

let root = URL(fileURLWithPath: "ART/Resources/Assets.xcassets", isDirectory: true)
let themes = [
    IconTheme(name: "Red", accent: "#C94D4D"),
    IconTheme(name: "Blue", accent: "#477DB8"),
    IconTheme(name: "Green", accent: "#56845D"),
    IconTheme(name: "Orange", accent: "#D47A35")
]

func drawCassetteIcon(accentHex: String, dark: Bool, destination: URL) throws {
    let size = 1024
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    context.imageInterpolation = .high

    let background = NSColor(hex: dark ? "#100D0B" : "#F6EFE2")
    let accent = NSColor(hex: accentHex)
    let ink = NSColor(hex: dark ? "#F6EFE4" : "#201812")
    let window = NSColor(hex: dark ? "#1C1612" : "#2A211B")

    background.setFill()
    NSBezierPath(rect: NSRect(x: 0, y: 0, width: size, height: size)).fill()

    // Soft offset colour field behind the cassette.
    accent.withAlphaComponent(0.16).setFill()
    NSBezierPath(ovalIn: NSRect(x: 90, y: 110, width: 844, height: 804)).fill()

    // Cassette shell.
    let shell = NSBezierPath(roundedRect: NSRect(x: 116, y: 208, width: 792, height: 608), xRadius: 92, yRadius: 92)
    accent.setFill()
    shell.fill()
    ink.withAlphaComponent(0.88).setStroke()
    shell.lineWidth = 18
    shell.stroke()

    // Top label.
    let label = NSBezierPath(roundedRect: NSRect(x: 194, y: 666, width: 636, height: 86), xRadius: 20, yRadius: 20)
    background.withAlphaComponent(0.94).setFill()
    label.fill()
    ink.withAlphaComponent(0.6).setStroke()
    label.lineWidth = 7
    label.stroke()

    // Tape window.
    let windowPath = NSBezierPath(roundedRect: NSRect(x: 190, y: 328, width: 644, height: 286), xRadius: 38, yRadius: 38)
    window.setFill()
    windowPath.fill()
    ink.withAlphaComponent(0.9).setStroke()
    windowPath.lineWidth = 12
    windowPath.stroke()

    // Reels and tape hubs.
    for centerX in [365.0, 659.0] {
        let outer = NSBezierPath(ovalIn: NSRect(x: centerX - 94, y: 424, width: 188, height: 188))
        accent.withAlphaComponent(0.95).setFill()
        outer.fill()
        ink.setStroke()
        outer.lineWidth = 14
        outer.stroke()

        let inner = NSBezierPath(ovalIn: NSRect(x: centerX - 40, y: 478, width: 80, height: 80))
        background.setFill()
        inner.fill()
        ink.setStroke()
        inner.lineWidth = 9
        inner.stroke()

        let hub = NSBezierPath()
        hub.move(to: NSPoint(x: centerX - 23, y: 518))
        hub.line(to: NSPoint(x: centerX + 23, y: 518))
        hub.move(to: NSPoint(x: centerX, y: 495))
        hub.line(to: NSPoint(x: centerX, y: 541))
        ink.setStroke()
        hub.lineWidth = 9
        hub.stroke()
    }

    let tape = NSBezierPath()
    tape.move(to: NSPoint(x: 459, y: 518))
    tape.curve(to: NSPoint(x: 565, y: 518), controlPoint1: NSPoint(x: 482, y: 555), controlPoint2: NSPoint(x: 542, y: 555))
    ink.withAlphaComponent(0.85).setStroke()
    tape.lineWidth = 12
    tape.stroke()

    // Lower tape guides.
    for x in [310.0, 512.0, 714.0] {
        let guide = NSBezierPath(ovalIn: NSRect(x: x - 15, y: 258, width: 30, height: 30))
        ink.withAlphaComponent(0.72).setFill()
        guide.fill()
    }

    let artText = "A.R.T."
    let textAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: 46, weight: .black),
        .foregroundColor: ink
    ]
    let textSize = (artText as NSString).size(withAttributes: textAttributes)
    artText.draw(at: NSPoint(x: (CGFloat(size) - textSize.width) / 2, y: 687), withAttributes: textAttributes)

    NSGraphicsContext.restoreGraphicsState()

    try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let png = bitmap.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "ARTIconGenerator", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not encode PNG"])
    }
    try png.write(to: destination, options: .atomic)
}

for theme in themes {
    for dark in [false, true] {
        let appearance = dark ? "Dark" : "Light"
        let iconName = "AppIcon\(theme.name)\(appearance)"
        let folder = root.appendingPathComponent("\(iconName).appiconset", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try drawCassetteIcon(
            accentHex: theme.accent,
            dark: dark,
            destination: folder.appendingPathComponent("Icon-1024.png")
        )

        let contents = """
        {
          "images" : [
            {
              "filename" : "Icon-1024.png",
              "idiom" : "universal",
              "platform" : "ios",
              "size" : "1024x1024"
            }
          ],
          "info" : {
            "author" : "xcode",
            "version" : 1
          }
        }
        """
        try contents.write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
        print("Generated \(iconName)")
    }
}
