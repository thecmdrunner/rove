![Rove: leave the laptop at home. Real Linux, running locally on your iPad. An iPad shows Rove's start screen.](brand/header.png)

# Rove

Linux on the iPad that feels like it belongs there. It runs locally, with no jailbreak and no remote desktop.

![The Rove desktop on an iPad Pro: a panel with network speed, processor, memory, battery and time, and a dock of apps](docs/desktop.png)

> **Status: early, and it runs.** An M5 iPad Pro runs Rove's XFCE desktop today, with touch, a dock and light and dark modes. It is set up by hand, on top of a Linux system that Omarchy installed. There is no ready-made image yet.

## What works today

- One app, one screen: install Linux, start it, shut it down.
- No Mac needed to start: Rove approves itself on the iPad, once.
- A real desktop with ordinary, overlapping windows. No tiling.
- Touch reaches Linux as real touches, up to three fingers at once. A tap with four opens the app's own controls.
- A dock for apps, and a panel with network speed, processor, memory, sound, battery and time.
- The desktop turns light or dark with the iPad: theme, icons, cursor, wallpaper and terminal.
- Two looks: Rove's own, and [Manjaro's XFCE edition](guest/MANJARO.md).
- Chromium, Firefox, a terminal, coding agents and Tailscale.
- Graphics through Metal at the iPad's full resolution, up to 120 Hz. Chrome and Chromium draw on the GPU, with their sandbox on.
- YouTube at 720p60 drops about 10 of 2,200 frames in the first half minute after a page loads, and close to none after that, in our tests on an M5 iPad Pro.
- A pointer that moves like the iPad's own, and scrolling with its momentum.
- A text clipboard shared with iPadOS.

## Who it's for

Someone with a MacBook on the desk and an iPad in the bag. You go out for coffee or to the beach with just the iPad, open Linux, and carry on: terminal, coding agents, browser, your own files. Back home, you pick up on the Mac.

It's a personal project built around that one trip.

## Vision

- **Touch first.** Swipe, pinch, long-press and type on screen. Linux sees real fingers, not a pretend mouse.
- **Slim and fast.** A small base that starts in seconds and carries only what it needs.
- **Leave the Mac at home.** It starts, runs and recovers with only the iPad.
- **Fine on bad Wi-Fi.** Local work needs no network. Remote sessions survive a dropped connection or a switch to another app.
- **Easy to hand over.** Clipboard, files and projects move between the iPad and the Mac.
- **Good outdoors.** Readable in sunlight, and easy on battery and heat.
- **Hard to break.** The system is read-only. Updates replace it whole, and you can go back if one goes wrong.
- **At home on the iPad.** Battery, rotation, clipboard, files, Pencil and keyboard behave as you expect.

## How it fits together

| Layer | Plan |
| --- | --- |
| iPad app | Rove 0.1.3, in [our fork of henge-ngx](https://github.com/thecmdrunner/henge-ngx/tree/rove). It runs ARM Linux on the iPad's ARM chip, so there is no x86 emulation. |
| Kernel | Henge's small Linux kernel, plus the few drivers Rove needs. |
| System | Arch Linux ARM today. The plan is a read-only image with two copies, so an update can be undone. |
| Your data | The plan is a separate disk that survives updates and resets. |
| Desktop | XFCE, on the labwc compositor. |
| Apps | pacman and Pamac today. Flatpak once the system is read-only. |
| Link to the Mac | Tailscale inside Linux, with sessions that reconnect. |

It draws through wlroots 0.20, which Henge already patches to reach Metal. GNOME Shell and KDE Plasma have their own display code, and each would need its own port.

## Set it up

Build the Rove app from [our fork](https://github.com/thecmdrunner/henge-ngx/tree/rove#building), open it and tap **Install**. That installs Omarchy, which the steps below turn into Rove's desktop. Copy `guest` and `brand` into Linux, then run these there as `arch`:

```sh
guest/install-xfce.sh       # the desktop
guest/install-layout.sh     # panel, dock, light and dark modes
guest/install-manjaro.sh    # optional: Manjaro's look and apps
```

Restart Linux to see it. [The guest guide](guest/README.md) covers removing the tiling desktop and changing the theme. `guest/verify.sh` checks the result.

## Hardware

What iPadOS lets an app reach decides most of this.

| Feature | Outlook | Notes |
| --- | --- | --- |
| Multi-touch | Works in tests | Up to three fingers. Four open the app's controls. Tested with simulated touches so far, not real fingers. |
| Keyboard, mouse, trackpad | Works today | |
| Sound output | In Henge | Linux finds the device. We have not listened to it yet. |
| Clipboard | Works today | Text only, both ways, in our fork. |
| Files | Works today | One folder shared with the Files app. |
| Battery | Works today | In the panel. Temperature is not shown yet. |
| Apple Pencil | Planned | iPadOS reports pressure, tilt and hover. Linux drawing apps can use all three. |
| Wi-Fi | Status only | Linux uses the iPad's connection. iPadOS has no general way for apps to scan for or manage networks, so you choose one, and sign in to café Wi-Fi, in iPadOS. |
| USB drives | To explore | Possibly through the Files app. |
| Other USB devices | Long shot | Needs an M-series iPad, a DriverKit driver, and permission from Apple for the devices it supports. |

## Limits to know about

- **One approval, once.** iPadOS lets an app run generated code only after a paired computer approves it. Rove pairs the iPad with itself, in [three steps](docs/without-the-mac.md). After that it starts Linux by itself, with no Mac. This needs a build signed with a paid Apple account.
- **No App Store.** You sign and install the app yourself. With a free Apple account, the signature lasts 7 days and the app needs a connected Mac for each start. A paid one lasts up to a year.
- **Smooth takes power.** An animation at 120 Hz keeps Linux on the fast cores. Turn on **Optimize battery** in Rove's settings, or the iPad's Low Power Mode, to stay at 60 Hz. Video is decoded in software.
- **Linux pauses in the background.** iPadOS suspends it when you switch to another app, so long jobs belong on the Mac.

## Roadmap

1. **Keep starting.** Warn before the signature or the pairing runs out.
2. **A day out.** Measure battery life, heat and sunlight readability. Make remote sessions reconnect.
3. **Native feel.** On-screen keyboard, rotation and gestures, tried with real fingers.
4. **First image.** A read-only system with a separate data disk and safe updates.
5. **Handover.** Projects and sessions that move between the iPad and the Mac.
6. **Extras.** Pencil, then USB.

## Credits

Rove depends on [Henge](https://github.com/Leviidev/Henge) by Leviidev and [henge-ngx](https://github.com/hartlco/henge-ngx) by hartlco, who did the hard part. The dock is [Crystal Dock](https://github.com/dangvd/crystal-dock), the icons are [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), and the cursor is KDE's Breeze.

Licensed under [GPL-2.0](LICENSE), like Henge. The patches in `guest/layout` change Crystal Dock and carry its license, GPL-3.0 or later. Rove is not affiliated with Apple or Manjaro. iPad and Apple Pencil are trademarks of Apple Inc.
