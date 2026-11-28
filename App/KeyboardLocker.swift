import Cocoa

/// Locks the keyboard for a set number of seconds without any special
/// permission: KeyLock covers every screen with its own window, makes itself
/// the active app, and puts the Mac in a kiosk-style mode so ⌘Tab, ⌘Q,
/// Force Quit, the Dock and the menu bar can't be used. Every key press then
/// arrives at KeyLock, which simply ignores it.
///
/// Key presses are only ever dropped: KeyLock never looks at which key was
/// pressed, never stores anything and never sends anything anywhere.
final class KeyboardLocker: ObservableObject {
    static let shared = KeyboardLocker()

    @Published private(set) var isLocked = false
    @Published private(set) var remaining = 0
    /// True while KeyLock is the active app, i.e. key presses really land on it.
    /// macOS only hands over focus on a click, so until then the overlay asks for one.
    @Published private(set) var hasFocus = false

    private var timer: Timer?
    private var keyMonitor: Any?
    private var observers: [NSObjectProtocol] = []
    private let overlay = OverlayController()

    /// Hard safety cap, regardless of what the settings say.
    static let maxSeconds = 300

    func lock(seconds: Int) {
        guard !isLocked else { return }
        remaining = min(max(seconds, 1), Self.maxSeconds)
        isLocked = true

        // Drop every key event before it reaches any window or menu (this also
        // swallows shortcuts like ⌘Q and ⌘W that would otherwise hit KeyLock).
        keyMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .flagsChanged]
        ) { _ in nil }

        activate()
        overlay.show(locker: self)
        NSApp.presentationOptions = [
            .hideDock,
            .hideMenuBar,
            .disableProcessSwitching,   // ⌘Tab
            .disableForceQuit,          // ⌥⌘Esc
            .disableSessionTermination, // power menu / log out
            .disableHideApplication,    // ⌘H
            .disableAppleMenu,
        ]
        hasFocus = NSApp.isActive

        // Key presses only reach KeyLock while it is the active app. Track that,
        // and if something else grabs focus (e.g. Spotlight), try to take it back;
        // if macOS doesn't allow it, the overlay asks for a click.
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: NSApplication.didBecomeActiveNotification,
                               object: nil, queue: .main) { [weak self] _ in
                guard let self, self.isLocked else { return }
                self.hasFocus = true
                NSApp.presentationOptions = NSApp.presentationOptions // re-apply
                self.overlay.focus()
            },
            center.addObserver(forName: NSApplication.didResignActiveNotification,
                               object: nil, queue: .main) { [weak self] _ in
                guard let self, self.isLocked else { return }
                self.hasFocus = false
                self.activate()
            },
        ]

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func unlock() {
        guard isLocked else { return }
        timer?.invalidate()
        timer = nil
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        NSApp.presentationOptions = []
        overlay.hide()
        isLocked = false
    }

    #if DEMO
    /// Only used by tools/demo to render the README animation.
    func setDemoState(locked: Bool, remaining: Int) {
        isLocked = locked
        self.remaining = remaining
        hasFocus = locked
    }
    #endif

    private func activate() {
        if #available(macOS 14.0, *) {
            NSApp.activate()
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
        overlay.focus()
    }

    private func tick() {
        // Only count down while the keyboard is really locked.
        guard hasFocus else { return }
        remaining -= 1
        if remaining <= 0 {
            unlock()
            NSSound(named: "Glass")?.play()
        }
    }
}
