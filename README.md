# Toboggan

Linux on the iPad that feels like it belongs there. It runs locally, with no jailbreak and no remote desktop.

When penguins want to move fast, they drop onto their bellies and glide over the ice. It's called tobogganing, and it's how Linux should feel under your fingers.

> **Status: design stage. There is nothing to install yet.** We have run Omarchy (Arch Linux with Hyprland) on an M5 iPad Pro using [henge-ngx](https://github.com/hartlco/henge-ngx): Metal graphics, network, keyboard, mouse and clipboard sync all work. Toboggan replaces that desktop with one made for touch.

## Vision

- **Touch first.** Swipe, pinch, long-press and type on screen. Linux sees real fingers, not a pretend mouse.
- **Slim and fast.** A small Debian base that starts in seconds and carries only what it needs.
- **Two ways to use it.** *Kiosk* starts straight into one app, such as a website, dashboard or terminal. *Tablet* is a full touch desktop.
- **Hard to break.** The system is read-only. Updates replace it whole, and you can go back if one goes wrong.
- **At home on the iPad.** Battery, rotation, clipboard, files, Pencil and keyboard behave as you expect.

## How it fits together

| Layer | Plan |
| --- | --- |
| iPad app | henge-ngx, through [our fork](https://github.com/thecmdrunner/henge-ngx). It runs ARM Linux on the iPad's ARM chip, so there is no x86 emulation. |
| Kernel | Henge's small Linux kernel, plus the few drivers Toboggan needs. |
| System | Read-only Debian image. Two copies are kept, so an update can be undone. |
| Your data | A separate disk that survives updates and resets. |
| Tablet mode | [Phosh](https://phosh.mobi), GNOME's touch shell for phones and tablets. |
| Kiosk mode | [Cage](https://github.com/cage-kiosk/cage), which shows a single app full screen. |
| Apps | Flatpak, so installing an app never changes the system. |

Why Phosh rather than full GNOME or KDE Plasma? Phosh and Cage both build on wlroots 0.20, which Henge already patches to draw through Metal. GNOME Shell and Plasma have their own display code, and each would need its own port.

## Hardware

What iPadOS lets an app reach decides most of this.

| Feature | Outlook | Notes |
| --- | --- | --- |
| Multi-touch and gestures | Planned first | Henge currently turns touch into trackpad movement. |
| Keyboard, mouse, trackpad | Works today | |
| Sound output | In Henge | Not tested by us yet. |
| Clipboard | Works today | Text only, both ways, in our fork. |
| Files | Works today | One folder shared with the Files app. |
| Battery and temperature | Planned | Henge already sends both to Linux. They need to appear in the status bar. |
| Apple Pencil | Planned | iPadOS reports pressure, tilt and hover. Linux drawing apps can use all three. |
| Wi-Fi | Status only | Linux uses the iPad's connection. iPadOS has no general way for apps to scan for or manage networks, so you choose one in Settings. |
| USB drives | To explore | Possibly through the Files app. |
| Other USB devices | Long shot | Needs an M-series iPad, a DriverKit driver, and permission from Apple for the devices it supports. |

## Limits to know about

- **Starting needs a helper.** iPadOS lets an app run generated code only after a debugger approves it. We use a connected Mac for that on each cold start. Henge also supports on-iPad helpers such as StikDebug, which we have not tested yet.
- **No App Store.** You sign and install the app yourself. With a free Apple account, the signature lasts 7 days.
- **Linux pauses in the background.** iPadOS suspends it when you switch to another app.
- **Kiosk mode can't lock the iPad.** Turn on Guided Access in iPadOS for that.

## Roadmap

1. **Real touch.** Add a multi-touch screen to Henge and test it on the Omarchy setup we already have.
2. **First image.** Read-only Debian that starts into Phosh, with a separate data disk.
3. **Kiosk mode.** One setting picks the app to start.
4. **Native feel.** On-screen keyboard, rotation, battery and smooth gestures.
5. **Safe updates.** Install, check and undo.
6. **Pencil.** Pressure, tilt and hover.
7. **Reach.** A simple start without a Mac, then USB.

## Credits

Toboggan depends on [Henge](https://github.com/Leviidev/Henge) by Leviidev and [henge-ngx](https://github.com/hartlco/henge-ngx) by hartlco, who did the hard part.

Licensed under [GPL-2.0](LICENSE), like Henge. Toboggan is not affiliated with Apple. iPad and Apple Pencil are trademarks of Apple Inc.
