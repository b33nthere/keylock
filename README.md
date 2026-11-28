# KeyLock

<p align="center"><img src="docs/demo.gif" alt="KeyLock: open it from the menu bar, lock the keyboard, every key is ignored during the countdown, then it unlocks automatically" width="880"></p>

A tiny macOS menu bar app that **locks your keyboard for a few seconds so you can clean it**, then unlocks it automatically.

- Pick how long to lock it (10 s to 5 min). Your choice is remembered.
- A full-screen countdown shows how long is left.
- Mouse and trackpad keep working, and there's an **Unlock now** button.
- **Needs no permissions at all.** No Accessibility, no Input Monitoring, no scary system prompts.

Requires macOS 13 Ventura or later. Runs natively on Apple Silicon and Intel.

## Install

1. Download `KeyLock-x.y.z.dmg` from the [Releases](../../releases) page.
2. Open it and drag **KeyLock** into **Applications**.
3. Open KeyLock. Because it isn't notarized by Apple (see [Why the warning?](#why-does-macos-warn-me)), macOS blocks it the first time:
   go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only have to do this once.
4. Pick a duration and click **Lock keyboard**.

KeyLock lives in the menu bar (keyboard icon at the top of the screen). Turn on **Open at login** in its menu to keep it there after a restart. If the icon is hidden (on MacBooks with a notch a full menu bar can hide it), just open KeyLock again from Applications and its window appears.

You can also start a lock straight from the terminal: `open -a KeyLock --args --lock 30`

## How it works

KeyLock doesn't hook into the system at all. While locked, it:

1. covers every screen with its own window and makes itself the active app, so every key press goes to KeyLock, which ignores it;
2. switches on macOS's built-in kiosk mode for itself, which turns off ⌘Tab, Force Quit, the Dock and the menu bar until the lock ends.

macOS only lets an app take keyboard focus when you click it. If KeyLock ever doesn't have focus, the countdown pauses and the screen says **Click anywhere to lock the keyboard**. The keyboard is only reported as locked when it really is.

## What still works while locked

- The top row of keys (F1–F12): brightness, volume, music, Mission Control, Spotlight, dictation and so on. macOS handles these itself before any app sees them, and blocking them would need the Accessibility permission. While cleaning they can only change brightness or volume, or briefly open something, which KeyLock closes again by taking focus back.
- The power button / Touch ID. Don't press it while cleaning.
- A few system-wide shortcuts may still open something (for example Spotlight). KeyLock immediately takes focus back.

## Can I trust it?

**No permissions.** KeyLock can't read what you type in other apps, can't see your screen, and macOS never asks you to grant it anything. Key presses that reach it are thrown away: the code never looks at which key was pressed. All of it is in [`App/KeyboardLocker.swift`](App/KeyboardLocker.swift).

**No network, no data.** The app contains no networking code at all. You can check:

```bash
grep -nE "URLSession|URLRequest|Network|socket|http" App/*.swift   # prints nothing
```

The only thing it saves is your chosen duration (in the standard macOS preferences for `app.keylock.KeyLock`).

**The download is built from this source, not on someone's laptop.** Every release `.dmg` is built by [GitHub Actions](.github/workflows/release.yml) on GitHub's own Macs, straight from the tagged commit, and comes with a signed [build provenance attestation](https://docs.github.com/actions/security-for-github-actions/using-artifact-attestations). Verify a download with the [GitHub CLI](https://cli.github.com):

```bash
gh attestation verify KeyLock-1.0.0.dmg --repo b33nthere/keylock
```

and compare its checksum with the `.sha256` file on the release:

```bash
shasum -a 256 KeyLock-1.0.0.dmg
```

**Or skip the download and build it yourself.** The whole app is three short Swift files.

## Build from source

Needs only the Xcode Command Line Tools (`xcode-select --install`), not the full Xcode.

```bash
./build.sh
```

This creates `build/KeyLock.app` and `build/KeyLock-1.0.0.dmg`.

The animation at the top is rendered from the app's real views on a made-up desktop (no screen recording): `tools/make-demo.sh` regenerates it.

## Why does macOS warn me?

Removing the "unidentified developer" warning requires a paid Apple Developer account ($99/year) to notarize the app. KeyLock is free and open source and isn't notarized (yet). The app is still code-signed (ad-hoc, with hardened runtime). The attestation above is how you can check that the download matches the source.

## Command-line version

Prefer the terminal? [`cli/keylock.swift`](cli/keylock.swift) does the same thing with no app at all:

```bash
swift cli/keylock.swift      # lock for 30 s
swift cli/keylock.swift 60   # lock for 60 s
```

Unlike the app, the script blocks keys system-wide (including media keys), so your terminal app needs the Accessibility permission for it.

## License

[MIT](LICENSE)
