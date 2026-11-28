// Renders docs/demo.gif, the animation at the top of the README.
//
// Every frame is drawn from KeyLock's real views (MenuView, OverlayView) on a
// made-up desktop, so nothing from the machine running this script (windows,
// files, names) can ever end up in the GIF. No screen recording involved.
//
// Usage: tools/make-demo.sh

import Cocoa
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Canvas

let canvas = CGSize(width: 800, height: 500)  // points
let renderScale: CGFloat = 2                  // render sharp, then downscale
let outputWidth = 880                         // GitHub README column width

let iconCenter = CGPoint(x: 726, y: 12)       // KeyLock's menu bar icon
let panelOrigin = CGPoint(x: 506, y: 30)      // top-left of the dropdown

_ = NSApplication.shared
NSApp.setActivationPolicy(.prohibited)
UserDefaults.standard.set(10.0, forKey: "lockSeconds")
let locker = KeyboardLocker.shared

// MARK: - Fake desktop pieces

struct Wallpaper: View {
    var body: some View {
        LinearGradient(
            colors: [Color(red: 0.16, green: 0.20, blue: 0.45),
                     Color(red: 0.42, green: 0.25, blue: 0.55),
                     Color(red: 0.85, green: 0.45, blue: 0.45)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }
}

struct MenuBar: View {
    var iconHighlighted: Bool
    var locked: Bool
    var body: some View {
        HStack(spacing: 16) {
            Spacer()
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            Image(systemName: locked ? "lock.fill" : "keyboard")
                .frame(width: 26, height: 20)
                .background(iconHighlighted ? Color.white.opacity(0.25) : .clear,
                            in: RoundedRectangle(cornerRadius: 4))
            Text("9:41")
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .frame(height: 24)
        .background(Color.black.opacity(0.28))
    }
}

/// A generic editor window with placeholder lines, so the desktop isn't empty.
struct DocumentWindow: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 7) {
                ForEach([Color.red, .yellow, .green], id: \.self) {
                    Circle().fill($0.opacity(0.85)).frame(width: 11, height: 11)
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(Color(white: 0.20))
            VStack(alignment: .leading, spacing: 11) {
                ForEach([0.9, 0.75, 0.82, 0.5, 0.88, 0.66, 0.4], id: \.self) { w in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 300 * w, height: 9)
                }
                Spacer()
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(white: 0.13))
        }
        .frame(width: 360, height: 250)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
    }
}

struct Panel: View {
    var body: some View {
        MenuView(locker: locker)
            .background(Color(white: 0.17), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12)))
            .shadow(color: .black.opacity(0.4), radius: 16, y: 6)
    }
}

struct Caption: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.55), in: Capsule())
    }
}

/// Shows which key is being pressed during the lock, and that it's ignored.
struct KeyHUD: View {
    var key: String
    var body: some View {
        HStack(spacing: 10) {
            Text(key)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 7))
            Text("ignored")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
        }
    }
}

struct Cursor: View {
    var pressed: Bool
    var body: some View {
        Image(systemName: "cursorarrow")
            .font(.system(size: pressed ? 20 : 22))
            .foregroundStyle(.black)
            .background(
                Image(systemName: "cursorarrow")
                    .font(.system(size: pressed ? 20 : 22, weight: .black))
                    .foregroundStyle(.white)
            )
    }
}

// MARK: - Scene

struct Scene: View {
    var panel = false
    var locked = false
    var cursor: CGPoint? = nil
    var pressed = false
    var key: String? = nil
    var caption: String? = nil

    var body: some View {
        ZStack(alignment: .topLeading) {
            Wallpaper()
            DocumentWindow().offset(x: 90, y: 110)
            if !locked {
                MenuBar(iconHighlighted: panel, locked: false)
                    .frame(width: canvas.width)
            }
            if panel {
                Panel().offset(x: panelOrigin.x, y: panelOrigin.y)
            }
            if locked {
                OverlayView(locker: locker)
                    .frame(width: canvas.width, height: canvas.height)
            }
            if let caption {
                Caption(text: caption)
                    .frame(width: canvas.width, height: canvas.height, alignment: .bottom)
                    .padding(.bottom, 26)
                    .frame(width: canvas.width, height: canvas.height)
            }
            if let key {
                KeyHUD(key: key)
                    .padding(24)
                    .frame(width: canvas.width, height: canvas.height, alignment: .bottomTrailing)
            }
            if let cursor {
                Cursor(pressed: pressed).offset(x: cursor.x - 6, y: cursor.y - 4)
            }
        }
        .frame(width: canvas.width, height: canvas.height, alignment: .topLeading)
        .clipped()
    }
}

// MARK: - Rendering

/// Renders a SwiftUI view through a real (offscreen) AppKit window, so native
/// controls like sliders and buttons draw exactly as they do in the app.
func renderFull(_ scene: Scene) -> CGImage {
    let host = NSHostingView(rootView: scene.environment(\.colorScheme, .dark))
    host.frame = CGRect(origin: .zero, size: canvas)
    let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentView = host
    host.layoutSubtreeIfNeeded()
    host.display()

    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: Int(canvas.width * renderScale), pixelsHigh: Int(canvas.height * renderScale),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    rep.size = canvas
    host.cacheDisplay(in: host.bounds, to: rep)
    return rep.cgImage!
}

/// Renders a frame and downscales it to the README width.
func render(_ scene: Scene) -> CGImage {
    let full = renderFull(scene)
    // Downscale to the README width.
    let outH = Int(CGFloat(outputWidth) * canvas.height / canvas.width)
    let ctx = CGContext(data: nil, width: outputWidth, height: outH, bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(full, in: CGRect(x: 0, y: 0, width: outputWidth, height: outH))
    return ctx.makeImage()!
}

var frames: [(CGImage, Double)] = []
func add(_ scene: Scene, _ seconds: Double) {
    frames.append((render(scene), seconds))
}

func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    let e = t * t * (3 - 2 * t) // ease in-out
    return CGPoint(x: a.x + (b.x - a.x) * e, y: a.y + (b.y - a.y) * e)
}

func move(from a: CGPoint, to b: CGPoint, steps: Int = 7, panel: Bool = false, caption: String? = nil) {
    for i in 1...steps {
        add(Scene(panel: panel, cursor: lerp(a, b, CGFloat(i) / CGFloat(steps)), caption: caption), 0.05)
    }
}

// MARK: - Storyboard

let start = CGPoint(x: 400, y: 330)
let lockButton = CGPoint(x: panelOrigin.x + 140, y: panelOrigin.y + 128)

locker.setDemoState(locked: false, remaining: 10)

// 1. The desktop, KeyLock in the menu bar.
add(Scene(cursor: start, caption: "KeyLock lives in your menu bar"), 1.6)
move(from: start, to: iconCenter, caption: "KeyLock lives in your menu bar")
add(Scene(cursor: iconCenter, pressed: true), 0.12)

// 2. Open the menu, pick the duration, lock.
add(Scene(panel: true, cursor: iconCenter), 0.7)
move(from: iconCenter, to: lockButton, panel: true)
add(Scene(panel: true, cursor: lockButton), 0.5)
add(Scene(panel: true, cursor: lockButton, pressed: true), 0.15)

// 3. Locked: count down while keys are pressed and ignored.
let keys: [Int: String] = [9: "A", 8: "⌘ Tab", 7: "⌘ Q", 6: "Esc", 5: "⌘ Space", 4: "⌥⌘ Esc"]
for n in stride(from: 10, through: 1, by: -1) {
    locker.setDemoState(locked: true, remaining: n)
    if let key = keys[n] {
        add(Scene(locked: true, key: key), 0.5)
        add(Scene(locked: true), 0.15)
    } else {
        add(Scene(locked: true), 0.65)
    }
}

// 4. Unlocked automatically.
locker.setDemoState(locked: false, remaining: 10)
add(Scene(cursor: lockButton, caption: "Unlocked automatically"), 2.2)

// MARK: - Write the GIF

let out = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "docs/demo.gif")
try? FileManager.default.createDirectory(at: out.deletingLastPathComponent(), withIntermediateDirectories: true)
let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
CGImageDestinationSetProperties(dest, [
    kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
] as CFDictionary)
for (image, delay) in frames {
    CGImageDestinationAddImage(dest, image, [
        kCGImagePropertyGIFDictionary: [
            kCGImagePropertyGIFDelayTime: delay,
            kCGImagePropertyGIFUnclampedDelayTime: delay,
        ],
    ] as CFDictionary)
}
guard CGImageDestinationFinalize(dest) else { fatalError("could not write \(out.path)") }
print("Wrote \(out.path) (\(frames.count) frames)")

// MARK: - Menu screenshot (docs/menu.png)

// The top-right corner of the desktop with the menu open, at full (2x) resolution.
locker.setDemoState(locked: false, remaining: 10)
let crop = CGRect(x: 456, y: 0, width: 344, height: 290)
let menuShot = renderFull(Scene(panel: true)).cropping(to: CGRect(
    x: crop.minX * renderScale, y: crop.minY * renderScale,
    width: crop.width * renderScale, height: crop.height * renderScale
))!
let menuURL = out.deletingLastPathComponent().appendingPathComponent("menu.png")
let menuDest = CGImageDestinationCreateWithURL(menuURL as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(menuDest, menuShot, nil)
CGImageDestinationFinalize(menuDest)
print("Wrote \(menuURL.path)")

// Optional: dump a few stills for checking, if a folder is given.
if CommandLine.arguments.count > 2 {
    let dir = URL(fileURLWithPath: CommandLine.arguments[2])
    for i in [0, 9, 18, 26, frames.count - 1] where i < frames.count {
        let d = CGImageDestinationCreateWithURL(dir.appendingPathComponent("frame-\(i).png") as CFURL,
                                                UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(d, frames[i].0, nil)
        CGImageDestinationFinalize(d)
    }
}
