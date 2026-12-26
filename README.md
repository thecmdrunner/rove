# Toboggan

Linux on the iPad that feels like it belongs there. It runs locally, with no jailbreak and no remote desktop.

When penguins want to move fast, they drop onto their bellies and glide over the ice. It's called tobogganing, and it's how Linux should feel under your fingers.

> **Status: design stage. There is nothing to install yet.** We have run Omarchy (Arch Linux with Hyprland) on an M5 iPad Pro using [henge-ngx](https://github.com/hartlco/henge-ngx): Metal graphics, network, keyboard, mouse and clipboard sync all work. Toboggan replaces that desktop with one made for touch.

## Who it's for

Someone with a MacBook on the desk and an iPad in the bag. You go out for coffee or to the beach with just the iPad, open Linux, and carry on: terminal, coding agents, browser, your own files. Back home, you pick up on the Mac.

It's a personal project built around that one trip.

## Vision

- **Touch first.** Swipe, pinch, long-press and type on screen. Linux sees real fingers, not a pretend mouse.
- **Slim and fast.** A small Debian base that starts in seconds and carries only what it needs.
- **Leave the Mac at home.** It starts, runs and recovers with only the iPad.
- **Fine on bad Wi-Fi.** Local work needs no network. Remote sessions survive a dropped connection or a switch to another app.
- **Easy to hand over.** Clipboard, files and projects move between the iPad and the Mac.
- **Good outdoors.** Readable in sunlight, and easy on battery and heat.
- **Hard to break.** The system is read-only. Updates replace it whole, and you can go back if one goes wrong.
- **At home on the iPad.** Battery, rotation, clipboard, files, Pencil and keyboard behave as you expect.

## How it fits together

| Layer | Plan |
| --- | --- |
| iPad app | henge-ngx, through [our fork](https://github.com/thecmdrunner/henge-ngx). It runs ARM Linux on the iPad's ARM chip, so there is no x86 emulation. |
| Kernel | Henge's small Linux kernel, plus the few drivers Toboggan needs. |
| System | Read-only Debian image. Two copies are kept, so an update can be undone. |
| Your data | A separate disk that survives updates and resets. |
| Desktop | [Phosh](https://phosh.mobi), GNOME's touch shell for phones and tablets. |
| Apps | Flatpak for desktop apps. Command-line tools install into your home folder. Neither changes the system. |
| Link to the Mac | Tailscale inside Linux, with sessions that reconnect. |

Why Phosh rather than full GNOME or KDE Plasma? Phosh builds on wlroots 0.20, which Henge already patches to draw through Metal. GNOME Shell and Plasma have their own display code, and each would need its own port.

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
| Wi-Fi | Status only | Linux uses the iPad's connection. iPadOS has no general way for apps to scan for or manage networks, so you choose one, and sign in to café Wi-Fi, in iPadOS. |
| USB drives | To explore | Possibly through the Files app. |
| Other USB devices | Long shot | Needs an M-series iPad, a DriverKit driver, and permission from Apple for the devices it supports. |

## Limits to know about

- **Starting needs a helper.** iPadOS lets an app run generated code only after a debugger approves it. We use a connected Mac for that on each cold start. Henge also supports on-iPad helpers such as StikDebug, which we have not tested yet.
- **No App Store.** You sign and install the app yourself. With a free Apple account, the signature lasts 7 days.
- **Linux pauses in the background.** iPadOS suspends it when you switch to another app, so long jobs belong on the Mac.

## Roadmap

1. **Start without the Mac.** Test the on-iPad helpers, and warn before the signature runs out.
2. **Real touch.** Add a multi-touch screen to Henge and test it on the Omarchy setup we already have.
3. **A day out.** Measure battery life, heat and sunlight readability. Make remote sessions reconnect.
4. **First image.** Read-only Debian that starts into Phosh, with a separate data disk and safe updates.
5. **Native feel.** On-screen keyboard, rotation, battery and smooth gestures.
6. **Handover.** Projects and sessions that move between the iPad and the Mac.
7. **Extras.** Pencil, then USB.

## Credits

Toboggan depends on [Henge](https://github.com/Leviidev/Henge) by Leviidev and [henge-ngx](https://github.com/hartlco/henge-ngx) by hartlco, who did the hard part.

Licensed under [GPL-2.0](LICENSE), like Henge. Toboggan is not affiliated with Apple. iPad and Apple Pencil are trademarks of Apple Inc.
