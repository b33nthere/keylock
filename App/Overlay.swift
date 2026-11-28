import Cocoa
import SwiftUI

/// A borderless window that can take keyboard focus and ignores every key.
final class LockWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
    override func flagsChanged(with event: NSEvent) {}
    override func performKeyEquivalent(with event: NSEvent) -> Bool { true }
}

/// Full-screen countdown shown on every display while the keyboard is locked.
/// It also has an "Unlock now" button, since the keyboard can't be used to cancel.
final class OverlayController {
    private var windows: [NSWindow] = []

    func show(locker: KeyboardLocker) {
        hide()
        for screen in NSScreen.screens {
            let window = LockWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.level = .screenSaver
            window.isOpaque = false
            window.backgroundColor = .clear
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.contentView = NSHostingView(rootView: OverlayView(locker: locker))
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            windows.append(window)
        }
        focus()
    }

    /// Makes the overlay the window that receives key presses.
    func focus() {
        windows.first?.makeKeyAndOrderFront(nil)
    }

    func hide() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
    }
}

struct OverlayView: View {
    @ObservedObject var locker: KeyboardLocker

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 56, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                Text(locker.hasFocus ? "Keyboard locked" : "Not locked yet")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
                Text("\(locker.remaining)")
                    .font(.system(size: 140, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .animation(.default, value: locker.remaining)
                if locker.hasFocus {
                    Text("Clean away. The mouse and trackpad still work.")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.7))
                } else {
                    Text("Click anywhere to lock the keyboard")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.yellow)
                }
                Button("Unlock now") { locker.unlock() }
                    .controlSize(.large)
                    .padding(.top, 12)
            }
        }
    }
}
