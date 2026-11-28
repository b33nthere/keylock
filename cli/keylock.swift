// keylock — temporarily lock the keyboard on macOS so you can clean it.
//
// Usage:
//   swift keylock.swift            # lock for the default time (30 s)
//   swift keylock.swift 60         # lock for 60 seconds
//   KEYLOCK_SECONDS=45 swift keylock.swift
//
// Requires Accessibility permission for the app you run it from
// (System Settings → Privacy & Security → Accessibility → Terminal / iTerm / …).

import Cocoa

// MARK: - Settings

let defaultSeconds = 30
let maxSeconds = 600 // safety cap: never lock longer than 10 minutes

func lockDuration() -> Int {
    let args = CommandLine.arguments.dropFirst()
    if args.contains("-h") || args.contains("--help") {
        print("""
        keylock — lock the keyboard for a while so you can clean it.

        Usage: keylock [seconds]
               KEYLOCK_SECONDS=<n> keylock

        Default: \(defaultSeconds) s, maximum: \(maxSeconds) s.
        The mouse/trackpad keeps working the whole time.
        """)
        exit(0)
    }
    let raw = args.first ?? ProcessInfo.processInfo.environment["KEYLOCK_SECONDS"]
    guard let raw else { return defaultSeconds }
    guard let n = Int(raw), n > 0 else {
        fputs("keylock: '\(raw)' is not a positive number of seconds\n", stderr)
        exit(1)
    }
    return min(n, maxSeconds)
}

// MARK: - Event tap

// Key presses, modifier keys, and "system defined" events
// (media keys: volume, brightness, play/pause, …).
let NX_SYSDEFINED: UInt32 = 14
let eventMask: CGEventMask =
    (1 << CGEventType.keyDown.rawValue) |
    (1 << CGEventType.keyUp.rawValue) |
    (1 << CGEventType.flagsChanged.rawValue) |
    (1 << NX_SYSDEFINED)

var tap: CFMachPort?

let callback: CGEventTapCallBack = { _, type, event, _ in
    // macOS disables slow taps; turn ours straight back on.
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    return nil // swallow the event
}

let seconds = lockDuration()

guard let createdTap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: eventMask,
    callback: callback,
    userInfo: nil
) else {
    fputs("""
    keylock: could not lock the keyboard (missing permission).

    Open System Settings → Privacy & Security → Accessibility
    and enable the app you are running this from (e.g. Terminal),
    then run keylock again.

    """, stderr)
    exit(1)
}
tap = createdTap

let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, createdTap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
CGEvent.tapEnable(tap: createdTap, enable: true)

// MARK: - Countdown

print("🔒 Keyboard locked for \(seconds) s — clean away. The mouse still works.")

var remaining = seconds
func show() {
    print("\r   unlocking in \(remaining) s ", terminator: "")
    fflush(stdout)
}
show()

Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
    remaining -= 1
    if remaining > 0 {
        show()
        return
    }
    timer.invalidate()
    CGEvent.tapEnable(tap: createdTap, enable: false)
    CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
    print("\r🔓 Keyboard unlocked.           ")
    NSSound(named: "Glass")?.play()
    // Give the sound a moment before exiting.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { exit(0) }
}

// If the process is killed, macOS removes the tap automatically,
// so the keyboard can never stay locked after keylock exits.
CFRunLoopRun()
