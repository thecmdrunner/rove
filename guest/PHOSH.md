# Phosh

Phosh is a second desktop, made for touch. XFCE stays the default. Both need `rove-session`, which `install-xfce.sh`
installs.

## Install

Copy these into the app's **Shared** folder: `guest/install-phosh.sh`, `guest/sessions/phosh` and
`guest/phoc/out/rove-phoc.tar.zst`. Then run this in the guest as `arch`:

```sh
bash ~/Shared/install-phosh.sh
```

It downloads about 264 MB and uses 1.2 GB. It upgrades nothing, and it is safe to run again. The log is
`~/Shared/rove-phosh.txt` and ends with `exit 0` when it worked.

## Switch

```sh
mkdir -p ~/.config/rove
echo phosh > ~/.config/rove/desktop   # or xfce
systemctl reboot
```

If Phosh does not start, Henge's recovery desktop does. Write `xfce` to the file there and restart.

## Use

- Swipe down from the top edge for quick settings, and up from the bottom edge for apps and open windows.
- `arch` has no password, so Phosh never locks by itself. If you lock it, swipe up to get back in.
- The iPad sets size and rotation. The rotation button in quick settings does nothing.
- The battery shows 0%, because Linux cannot see the iPad's battery.

## What the installer changes for every desktop

- Desktops can no longer take over the power key, because the app uses it to shut Linux down.
- File indexing, location and calendar alarms, which come with Phosh's packages, do not start on their own.

## Build Phoc

Phoc is Phosh's compositor. The packaged one cannot draw on Henge's display, so this builds one that can. It goes in
`/usr/local/lib/rove/phoc` and leaves the package alone. Docker is required.

```sh
guest/phoc/build.sh <henge-ngx checkout>
```

Build it again when Phosh, wlroots or Henge changes version. The installer stops if the libraries no longer fit.

## License

Phoc is GPL-3.0-or-later. The build links it with files from henge-ngx, which carries the GPL version 2 and does not say
"or later". Those two licenses do not combine, so keep the built archive private unless Henge's author agrees to
GPL-3.0. The build script reads Henge's files from your checkout, and this repository has no copy of them.
