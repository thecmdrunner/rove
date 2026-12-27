#!/bin/bash
# Installs the iPad layout over XFCE: a panel with the iPad's battery on top, a dock at the bottom,
# Papirus icons, Breeze cursors, no Henge bar, and light or dark to match the iPad.
# Run in the guest as arch, after install-xfce.sh. Safe to run again. Restart the guest to see it.
# Log: ~/Shared/rove-layout.txt
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
share=/usr/local/share/rove/layout

# Installs only what is missing, and stops if that would replace something installed: Henge's libraries fit these versions.
install_missing() { # [--asdeps] PACKAGE...
    local flag=() missing plan upgrades
    if [[ $1 == --asdeps ]]; then flag=(--asdeps); shift; fi
    mapfile -t missing < <(pacman -T "$@" || true)
    if [[ -z ${missing[*]} ]]; then return; fi
    plan=$(pacman -S --print --print-format %n "${missing[@]}")
    upgrades=$(grep -Fxf <(pacman -Qq) <<< "$plan" || true)
    if [[ -n $upgrades ]]; then echo "Stopped. This would replace installed packages:" $upgrades; return 1; fi
    sudo pacman -S --noconfirm --noprogressbar "${flag[@]}" "${missing[@]}"
}

build_dock() {
    if [[ $(pacman -Q crystal-dock 2>/dev/null) == 'crystal-dock 2.16-7' ]]; then echo "The dock is already installed."; return; fi
    local dir new
    dir=$(mktemp -d)
    cp "$here"/layout/{PKGBUILD,touch.patch} "$dir/"
    mapfile -t new < <(comm -13 <(pacman -Qq | sort) <(printf '%s\n' cmake git | sort))
    install_missing --asdeps cmake git layer-shell-qt qt6-base wayland
    (cd "$dir" && makepkg --noconfirm)
    sudo pacman -U --noconfirm --noprogressbar "$dir"/crystal-dock-*.pkg.tar.*
    if [[ -n ${new[*]} ]]; then sudo pacman -Rs --noconfirm --noprogressbar "${new[@]}"; fi
    rm -rf "$dir"
}

build_helper() {
    local expected bin
    # The app and its helper must agree on the graphics protocol. The helper that came with the app knows the number.
    expected=$(sed -n 's/^#define HVK_EXPECTED_DEFAULT \(.*\)/\1/p' "$here/helper/expected.h")
    bin=$(mktemp)
    gcc -O2 -Wall -Wextra -s -DHVK_EXPECTED="$expected" -o "$bin" "$here/helper/henge-helper.c" \
        $(pkg-config --cflags --libs gtk+-3.0 gtk-layer-shell-0)
    sudo install -Dm755 "$bin" /usr/local/lib/rove/henge-helper
    rm "$bin"
}

# Settings saved for an earlier panel would win over the new layout.
reset_panel() {
    local saved=~/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml
    [[ -e $saved ]] || return 0
    if grep -q '"plugin-101"' "$saved"; then return 0; fi
    cp "$saved" "$saved.before-layout"
    if xfconf-query -c xfce4-panel -l > /dev/null 2>&1; then xfconf-query -c xfce4-panel -p / -r -R; fi
    rm -f "$saved"
}

main() {
    ((EUID != 0)) || { echo "Run this as arch, not root."; return 1; }
    [[ -x /usr/local/lib/rove/sessions/xfce ]] || { echo "Run install-xfce.sh first."; return 1; }
    sudo -n true
    install_missing python-gobject xfce4-genmon-plugin xfce4-taskmanager papirus-icon-theme breeze-cursors
    build_dock
    build_helper
    for file in battery stats dock appearance ipad-pointer; do
        sudo install -Dm755 "$here/layout/$file" "/usr/local/lib/rove/$file"
    done
    sudo ln -sfn /usr/local/lib/rove/appearance /usr/local/bin/rove-appearance
    sudo install -Dm755 "$here/sessions/xfce" /usr/local/lib/rove/sessions/xfce
    sudo mkdir -p "$share"
    sudo cp -rT "$here/layout/xdg" "$share/xdg"
    sudo cp -rT "$here/layout/crystal-dock" "$share/crystal-dock"
    sudo cp "$here/layout/appearance.conf" "$share/"
    # Some settings pages only work under X11 and would close without a word.
    sudo mkdir -p /usr/local/share/applications
    sudo cp "$here"/layout/applications/*.desktop /usr/local/share/applications/
    reset_panel
    if [[ -e ~/.config/gtk-3.0/bookmarks ]]; then sed -i 's/ Henge Shared$/ iPad files/' ~/.config/gtk-3.0/bookmarks; fi
    ldd /usr/bin/crystal-dock /usr/local/lib/rove/henge-helper | grep 'not found' && return 1
    echo "The layout is installed. Restart the guest to see it."
}

log=~/Shared/rove-layout.txt
[[ -w ~/Shared ]] || log=~/rove-layout.txt
set +e
(set -e; main) > >(tee "$log") 2>&1
status=$?
wait
echo "exit $status" | tee -a "$log"
exit "$status"
