#!/bin/bash
# Adds Phosh next to the current desktop. Run in the guest as arch. Safe to
# repeat. Does not change which desktop starts. See PHOSH.md.
set -uo pipefail
log=$HOME/Shared/rove-phosh.txt
if [[ ${1:-} != --logged ]]; then
    "$BASH" "$0" --logged < /dev/null 2>&1 | tee "$log"
    status=${PIPESTATUS[0]}
    echo "exit $status" | tee -a "$log"
    exit "$status"
fi
set -e
here=$(cd "$(dirname "$0")" && pwd)
archive=$HOME/Shared/rove-phoc.tar.zst
session=$here/sessions/phosh
[[ -f $session ]] || session=$here/phosh
[[ $(id -un) == arch ]] || { echo "Run this as arch."; exit 1; }
for file in "$archive" "$session" "$here/rove-desktop"; do
    [[ -s $file ]] || { echo "Missing $file"; exit 1; }
done
put() { sudo install -Dm644 /dev/stdin "$1"; }
enabled() {
    systemctl list-unit-files --state=enabled,enabled-runtime --no-legend | sed 's/^/system /'
    systemctl --global list-unit-files --state=enabled,enabled-runtime --no-legend | sed 's/^/user /'
}

echo "== packages"
before=$(enabled)
packages=(phosh stevia phosh-mobile-settings gnome-backgrounds hunspell-en_us zenity)
# Start with the package lists that match this system. Refresh them only if the
# mirror no longer has those files. Never upgrade what is installed: Henge's
# libraries fit these versions.
install_packages() {
    local missing plan upgrades
    mapfile -t missing < <(pacman -T "${packages[@]}")
    [[ -n ${missing[*]} ]] || return 0
    plan=$(pacman -S --print --print-format %n "${missing[@]}") || return 1
    upgrades=$(grep -Fxf <(pacman -Qq) <<< "$plan") || true
    if [[ -n $upgrades ]]; then
        echo "Stopped. This would replace installed packages:" $upgrades
        exit 1
    fi
    sudo pacman -S --noconfirm --noprogressbar "${missing[@]}"
}
for attempt in 1 2 3 4; do
    if ((attempt > 2)); then sudo pacman -Sy || true; fi
    if install_packages; then break; fi
    sleep 5
done
pacman -Q "${packages[@]}" phoc

echo "== phoc with Henge's display"
# The copy in use stays until the new one has started.
new=/usr/local/lib/rove/phoc.new
sudo rm -rf "$new"
sudo mkdir -p "$new"
sudo tar --zstd -xf "$archive" -C "$new" --strip-components=5 usr/local/lib/rove/phoc
phoc=$new/bin/phoc
if ldd "$phoc" | grep 'not found'; then
    echo "This phoc was built for other library versions. Run guest/phoc/build.sh again."
    exit 1
fi
"$phoc" --version
if [[ $("$phoc" --version) != "$(phoc --version)" ]]; then
    echo "Warning: the packaged phoc has another version: $(phoc --version)"
fi
sudo rm -rf /usr/local/lib/rove/phoc
sudo mv "$new" /usr/local/lib/rove/phoc

echo "== session"
sudo install -Dm755 "$session" /usr/local/lib/rove/sessions/phosh
sudo install -Dm755 "$here/rove-desktop" /usr/local/bin/rove-desktop
entry() { # NAME DESKTOP SHOWN-IN ICON: an app menu entry that switches desktops
    printf '[Desktop Entry]\nType=Application\nName=Switch to %s\nComment=Restarts Linux\nExec=rove-desktop %s --ask\nIcon=%s\nCategories=System;\nOnlyShowIn=%s;\n' \
        "$1" "$2" "$4" "$3" | put "/usr/share/applications/rove-switch-$2.desktop"
}
entry Phosh phosh XFCE phone
entry XFCE xfce Phosh computer
# arch has no password. Start unlocked, never lock on idle, and let a swipe open
# the lock screen. Show every app, not only those made for phones. These defaults
# apply in Phosh only. Henge always has a keyboard attached, which would keep the
# on-screen one closed.
put /usr/share/glib-2.0/schemas/99_rove.phosh.gschema.override <<'END'
[mobi.phosh.shell:Phosh]
app-filter-mode=[]

[mobi.phosh.osk:Phosh]
ignore-hw-keyboards=true

[mobi.phosh.shell.lockscreen:Phosh]
require-unlock=false

[org.gnome.desktop.screensaver:Phosh]
lock-enabled=false

[org.gnome.desktop.session:Phosh]
idle-delay=0

[org.gnome.settings-daemon.plugins.power:Phosh]
sleep-inactive-ac-type='nothing'
sleep-inactive-battery-type='nothing'
END
sudo glib-compile-schemas --strict /usr/share/glib-2.0/schemas
put /etc/systemd/user/mobi.phosh.Shell.service.d/rove.conf <<'END'
[Service]
ExecStart=
ExecStart=/usr/lib/phosh/phosh --unlocked
END
# Phosh brings its own keyboard. IBus would only use memory.
sudo ln -sfn /dev/null /etc/systemd/user/org.freedesktop.IBus.session.GNOME.service
# The app shuts Linux down with the power key. Do not let a desktop take it.
put /etc/polkit-1/rules.d/50-rove-power-key.rules <<'END'
polkit.addRule(function(action, subject) {
    if (action.id == "org.freedesktop.login1.inhibit-handle-power-key") {
        return polkit.Result.NO;
    }
});
END
systemctl --user daemon-reload || true # the restart does it too

echo "== nothing new starts on its own"
# The packages add autostart files that would run in XFCE too. Omarchy hides its
# own with a file that GNOME's session ignores, because it has no name or command.
mkdir -p "$HOME/.config/autostart"
hide=()
for name in localsearch-3 geoclue-demo-agent org.gnome.Evolution-alarm-notify user-dirs-update-gtk; do
    # A file that is already there is the user's choice, or ours from an earlier run.
    if [[ ! -e $HOME/.config/autostart/$name.desktop ]]; then hide+=("$name"); fi
done
for file in "$HOME"/.config/autostart/*.desktop; do
    if [[ -f $file && $(< "$file") == $'[Desktop Entry]\nHidden=true' ]]; then hide+=("$(basename "$file" .desktop)"); fi
done
for name in "${hide[@]}"; do
    printf '[Desktop Entry]\nType=Application\nName=%s\nExec=true\nHidden=true\n' "$name" \
        > "$HOME/.config/autostart/$name.desktop"
done
added=$(comm -13 <(sort <<< "$before") <(enabled | sort))
while read -r scope unit _; do
    [[ -n $unit ]] || continue
    echo "Disabling new $scope unit $unit"
    if [[ $scope == user ]]; then sudo systemctl --global disable "$unit"; else sudo systemctl disable --now "$unit"; fi
done <<< "$added"
echo "Boot target: $(systemctl get-default)"
echo "Phosh is installed. Default desktop: $(cat "$HOME/.config/rove/desktop" 2>/dev/null || echo not set)"
