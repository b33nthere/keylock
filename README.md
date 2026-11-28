<div align="center">

# KeyLock

**Lock your Mac's keyboard for a few seconds so you can clean it.**<br>
A tiny menu bar app. No permissions, no setup, no scary system prompts.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)
![Apple Silicon and Intel](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-555555)
![Permissions: none](https://img.shields.io/badge/permissions-none-brightgreen)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

![KeyLock: open it from the menu bar, lock the keyboard, every key is ignored during the countdown, then it unlocks automatically](docs/demo.gif)

**[⬇ Download the latest release](https://github.com/b33nthere/keylock/releases/latest)**

</div>

## What you get

| | |
|---|---|
| **One-click lock** | Click the keyboard icon in the menu bar, pick how long (10 seconds to 5 minutes) and hit **Lock keyboard**. Every key press is ignored, including ⌘Tab, ⌘Q and Force Quit. |
| **Countdown** | A full-screen countdown shows how long is left, on every screen. When it hits zero the keyboard unlocks by itself with a little chime. |
| **Mouse still works** | The mouse and trackpad keep working the whole time, and an **Unlock now** button ends the lock early. |
| **Lives in the menu bar** | No Dock icon, no windows popping up. Turn on **Open at login** and it's always there. |
| **No permissions** | KeyLock never asks for Accessibility, Input Monitoring or anything else. macOS shows no "this app can control your Mac" warnings. |

## The menu

<div align="center">
<img src="docs/menu.png" width="344" alt="KeyLock menu with the duration slider, Lock keyboard button and Open at login">
</div>

| Setting | What it does |
|---|---|
| **Duration** | How long the keyboard stays locked, from 10 seconds to 5 minutes. Remembered for next time. |
| **Lock keyboard** | Starts the lock. |
| **Open at login** | Starts KeyLock when you log in, so it's always in the menu bar. Off by default. |
| **Quit** | Closes KeyLock. |

## Install

1. Download **KeyLock-x.y.z.dmg** from the [latest release](https://github.com/b33nthere/keylock/releases/latest).
2. Open it and drag **KeyLock** into **Applications**.
3. Open KeyLock. The first time, macOS says it can't verify the developer (see [why](#why-does-macos-warn-me)). Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.

A short window tells you KeyLock is now in the menu bar. That's it.

> **Can't see the icon?** On MacBooks with a notch, a full menu bar can hide it. Open KeyLock again from Applications and its window appears.

## What still works while locked

- **The top row (F1–F12):** brightness, volume, music, Mission Control, Spotlight, dictation. macOS handles these keys itself before any app sees them, and blocking them would need the Accessibility permission. While cleaning they can only change brightness or volume, or briefly open something, which KeyLock closes again.
- **The power button / Touch ID.** Don't press it while cleaning.

## Can I trust it?

- **No permissions.** KeyLock can't read what you type in other apps and can't see your screen. Key presses that reach it are thrown away without looking at which key was pressed. All of it is in [`App/KeyboardLocker.swift`](App/KeyboardLocker.swift).
- **No network, no data.** There's no networking code at all. The only thing saved is your chosen duration. Check it yourself:
  ```bash
  grep -nE "URLSession|URLRequest|Network|socket|http" App/*.swift   # prints nothing
  ```
- **Built by GitHub, not on someone's laptop.** Every release is built by [GitHub Actions](.github/workflows/release.yml) straight from the tagged source and comes with a signed [build attestation](https://docs.github.com/actions/security-for-github-actions/using-artifact-attestations). Verify a download:
  ```bash
  gh attestation verify KeyLock-1.0.0.dmg --repo b33nthere/keylock
  shasum -a 256 KeyLock-1.0.0.dmg   # compare with the .sha256 file on the release
  ```
- **Small enough to read.** The whole app is four short Swift files.

## How it works

- **The lock** ([`KeyboardLocker.swift`](App/KeyboardLocker.swift)): KeyLock covers every screen with its own window and makes itself the active app, so every key press goes to KeyLock, which ignores it. It also turns on macOS's built-in kiosk mode for itself, which switches off ⌘Tab, Force Quit, the Dock and the menu bar until the lock ends.
- **Focus check:** macOS only hands keyboard focus to an app when you click it. If KeyLock ever doesn't have focus, the countdown pauses and the screen says **Click anywhere to lock the keyboard**, so it never claims to be locked when it isn't.
- **The overlay** ([`Overlay.swift`](App/Overlay.swift)) and **the menu** ([`MenuView.swift`](App/MenuView.swift)) are plain SwiftUI.

## Build from source

Needs only the Xcode Command Line Tools (`xcode-select --install`), not the full Xcode.

```bash
./build.sh
```

This creates `build/KeyLock.app` and `build/KeyLock-1.0.0.dmg`. Apps you build yourself open without any warning.

The animation and the menu screenshot above are rendered from the app's real views on a made-up desktop, not recorded from a screen. `tools/make-demo.sh` regenerates them.

## Command-line version

Prefer the terminal? [`cli/keylock.swift`](cli/keylock.swift) locks the keyboard without any app:

```bash
swift cli/keylock.swift      # lock for 30 seconds
swift cli/keylock.swift 60   # lock for 60 seconds
```

Unlike the app, the script blocks keys system-wide (including the top row), so your terminal app needs the Accessibility permission for it.

You can also start the app's lock from the terminal: `open -a KeyLock --args --lock 30`

## Uninstall

Turn off **Open at login**, quit KeyLock, and drag it from Applications to the Trash.

## Why does macOS warn me?

Removing the "can't verify the developer" warning requires a paid Apple Developer account ($99/year) to notarize the app. KeyLock is free and open source and isn't notarized (yet). It is still code-signed (ad-hoc, with hardened runtime), and the attestation above lets you check that the download matches the source.

## License

[MIT](LICENSE)
