# The Manjaro look

`install-manjaro.sh` gives Rove's XFCE desktop the look and default apps of Manjaro's XFCE edition. The system stays
Arch Linux ARM. Rove is not affiliated with Manjaro.

    install-manjaro.sh             the look, the small default apps and Pamac
    install-manjaro.sh --full      also LibreOffice, Thunderbird, GIMP, codecs, more fonts and wallpapers
    install-manjaro.sh --no-pamac  leave out Pamac, which is built from source on the device

Run it after `install-xfce.sh`, then restart. The log is `~/Shared/rove-manjaro.txt`.

## What is Manjaro's

Downloaded from Manjaro's mirror and checked against the packager's key in `manjaro/trusted-keys`:

- Matcha for GTK, its Kvantum version for Qt, the Illyria and older wallpapers, the menu icon
- Manjaro's settings for the panel, menu, terminal, notifications and Thunar
- the zsh setup with its prompt, Manjaro Hello and MenuLibre

Pamac is Manjaro's source, built here for aarch64. Manjaro only publishes it for x86_64.

## What is different, and why

| | |
|---|---|
| Icons and cursor | Papirus and KDE's Breeze, by choice. Manjaro uses Papirus-Maia and its own copy of Breeze. |
| Title bars | Same order, colours and shapes, drawn again for labwc. 40 px high instead of 28, for fingers. |
| Light and dark | `appearance.conf` names a set for each. Manjaro itself has light windows with dark title bars. |
| Clipboard | Clipman is a panel plugin. Its tray icon needs X11. |
| Login shell | Still bash, because it starts the desktop. The terminal opens zsh. |
| Lock, switch user | Hidden. They need X11 and a login screen. |
| Not installed | Manjaro's kernels, mirrors, keyring, release files, driver and settings managers, Timeshift, firewall, browser branding. They change the base system, are x86_64 only, or need kernel features the guest lacks. |

`/etc/os-release` and `/etc/pacman.conf` are not touched, and pacman never gets a Manjaro repository.

## Settings

Manjaro puts its settings in `/etc/skel`, which only reaches new users. Here they go to
`/usr/local/share/rove/themes/manjaro`, under your own, so anything you change in Settings wins. The script creates one
file in your home folder, `~/.zshrc`, and only when there is none.

    rove-theme          show the theme in use
    rove-theme rove     Rove's own look
    rove-theme manjaro  back to this one

It takes effect at the next login. The apps stay installed either way.

## Updates

`sudo pacman -Syu` or Pamac updates the Arch Linux ARM packages. Manjaro's packages, the prompt and Pamac update only
when you run `install-manjaro.sh` again, with newer versions pinned in the `PKGBUILD` files for the last two. An AUR
helper may offer packages with the same names: ignore those. `~/.cache/rove-manjaro` can be deleted.

If a signature check fails because Manjaro changed packager, compare the new key with Manjaro's keyring before adding
its fingerprint to `trusted-keys`.

## Name and licences

"Manjaro" and its logo are registered trademarks of Manjaro GmbH & Co. KG, and the logo is on the wallpaper and the
menu button. Ask them before using either to promote Rove. Most of the packages are GPL. Rove downloads them from
Manjaro and republishes none.
