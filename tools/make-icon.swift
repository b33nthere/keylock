// Draws the app icon (1024×1024 PNG) from an SF Symbol, so no binary
// image files need to live in the repo.
// Usage: swift tools/make-icon.swift <output.png>

import Cocoa

let output = CommandLine.arguments.dropFirst().first ?? "icon.png"
let size: CGFloat = 1024

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// Rounded square background with a blue gradient.
let inset: CGFloat = 100
let rect = NSRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
let background = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
NSGradient(
    starting: NSColor(calibratedRed: 0.30, green: 0.55, blue: 1.00, alpha: 1),
    ending: NSColor(calibratedRed: 0.12, green: 0.25, blue: 0.75, alpha: 1)
)!.draw(in: background, angle: -90)

func symbol(_ name: String, pointSize: CGFloat) -> NSImage {
    let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .semibold)
        .applying(.init(paletteColors: [.white]))
    return NSImage(systemSymbolName: name, accessibilityDescription: nil)!
        .withSymbolConfiguration(config)!
}

func draw(_ image: NSImage, centeredAt center: NSPoint) {
    let s = image.size
    image.draw(in: NSRect(x: center.x - s.width / 2, y: center.y - s.height / 2,
                          width: s.width, height: s.height))
}

draw(symbol("keyboard", pointSize: 330), centeredAt: NSPoint(x: size / 2, y: size / 2 - 40))
draw(symbol("lock.fill", pointSize: 190), centeredAt: NSPoint(x: size / 2, y: size / 2 + 230))

NSGraphicsContext.current = nil
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
