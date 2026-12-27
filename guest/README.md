# Desktop scripts for the Linux guest

Run these inside the guest as `arch`. Each one writes a log to `~/Shared` that ends with `exit 0` when it worked.

| Script | What it does |
| --- | --- |
| `install-xfce.sh` | Installs XFCE and makes it the desktop that starts at boot. Safe to run again. It upgrades nothing and leaves the tiling desktop installed. |
| `install-layout.sh` | Adds the panel with system stats, the dock, Papirus icons, Breeze cursors, and light and dark modes that follow the iPad. Run it after `install-xfce.sh`. |
| `install-manjaro.sh` | Adds [Manjaro's look and apps](MANJARO.md). |
| `install-phosh.sh` | Adds [Phosh](PHOSH.md), a second desktop made for touch. |
| `verify.sh` | Checks the running desktop. |
| `remove-tiling.sh` | Prints what it would remove and keep: Hyprland, sway, Omarchy's shell and settings, and what only they need. |
| `remove-tiling.sh --yes` | Removes it. Works only from a terminal in the running XFCE desktop. |

Restart the guest after installing. Look at XFCE first, and remove the tiling desktop once you are happy with it.

## How the desktop starts

The login on tty1 runs `/usr/local/bin/rove-session` from `~/.bash_profile`. It sets up Henge's display and GPU, then
starts `/usr/local/lib/rove/sessions/<name>`, where `<name>` is the content of `~/.config/rove/desktop` (default `xfce`).
If that desktop fails, Henge's recovery desktop starts instead. To go straight to the recovery desktop, run
`touch ~/.config/henge-recovery` and restart. Delete the file to leave it.

XFCE has no Wayland window manager of its own yet, so its windows are managed by Henge's build of labwc.

## Light and dark

The desktop follows the iPad. `rove-appearance light` or `rove-appearance dark` keeps one of them, and `rove-appearance auto`
follows the iPad again. What each mode uses is in `layout/appearance.conf`, and a theme can bring its own.

## Putting a theme over it

A theme layer goes in `/usr/local/share/rove/theme`, which `install-xfce.sh` never writes to:

- `theme/xdg` comes first in `XDG_CONFIG_DIRS`. XFCE settings in `theme/xdg/xfce4/xfconf/xfce-perchannel-xml/*.xml`
  replace the defaults one setting at a time, so a file needs only the settings it changes.
- `theme/labwc`, if it has an `rc.xml`, replaces the whole labwc folder. Start from a copy of `/usr/local/share/rove/xfce/labwc`.

What the user changes in Settings is stored in `~/.config/xfce4` and wins over both. XFCE also saves
`/Gtk/DecorationLayout` there at the first login, so a layer that changes the title bar buttons has to set that one with
`xfconf-query`. A user's own window settings go in `~/.config/rove/labwc`.

## Updates

Update with `sudo pacman -Syu`. `omarchy update` is gone after the removal. `install-xfce.sh` adds
`IgnorePkg = labwc wlroots0.20` to `/etc/pacman.conf`, because Henge's patched wlroots only fits these versions.
Remove that line when a new Henge release brings newer ones.

## Going back

Before the removal, switch the boot desktop back and restart:

```sh
sed -i 's|rove-session|henge-session|' ~/.bash_profile
```

After the removal, put the packages and settings back from the backup folder, then restart:

```sh
b=$(ls -d ~/rove-backup-* | tail -n1)
sudo pacman -S --needed --asdeps $(cut -d' ' -f1 "$b/packages-removed.txt")
sudo pacman -D --asexplicit $(cut -d' ' -f1 "$b/packages-removed.txt" | grep -Fxf - "$b/packages-installed-by-name.txt")
sudo mv "$b/system/omarchy" /usr/local/lib/henge/
cp -r "$b/.bashrc" "$b/.config" "$b/.local" ~/
sed -i 's|rove-session|henge-session|' ~/.bash_profile
```
