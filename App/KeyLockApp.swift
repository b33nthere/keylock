import SwiftUI

@main
struct KeyLockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var locker = KeyboardLocker.shared

    var body: some Scene {
        MenuBarExtra("KeyLock", systemImage: locker.isLocked ? "lock.fill" : "keyboard") {
            MenuView(locker: locker)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// KeyLock normally lives only in the menu bar. This window is shown the very
    /// first time it runs (so people know where it went) and whenever it is opened
    /// again while already running, because on MacBooks with a notch the menu bar
    /// icon can be hidden when the menu bar is full.
    private lazy var window: NSWindow = {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "KeyLock"
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(
            rootView: MenuView(locker: KeyboardLocker.shared, isWindow: true)
        )
        window.center()
        return window
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // `open -a KeyLock --args --lock 30` locks straight away for 30 seconds.
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--lock") {
            let seconds = args.indices.contains(i + 1) ? Int(args[i + 1]) : nil
            let saved = UserDefaults.standard.object(forKey: "lockSeconds") as? Double
            KeyboardLocker.shared.lock(seconds: seconds ?? Int(saved ?? 30))
        } else if !UserDefaults.standard.bool(forKey: "hasLaunchedBefore") {
            UserDefaults.standard.set(true, forKey: "hasLaunchedBefore")
            showWindow()
        }
    }

    /// Opening KeyLock again (Dock, Launchpad, Spotlight, Finder) brings the window back.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !KeyboardLocker.shared.isLocked { showWindow() }
        return true
    }

    private func showWindow() {
        window.makeKeyAndOrderFront(nil)
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
