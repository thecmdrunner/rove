#!/bin/bash
# Installs XFCE and makes it the desktop that starts at boot. Run in the guest as arch.
# Safe to run again. Changes nothing that is running now: restart the guest to see it.
# Log: ~/Shared/rove-xfce.txt
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
share=/usr/local/share/rove/xfce
packages=(xfce4-session xfce4-panel xfdesktop xfce4-settings xfce4-appfinder xfce4-whiskermenu-plugin
    xfce4-terminal xfce4-notifyd xfce4-screenshooter xfce4-pulseaudio-plugin pavucontrol
    network-manager-applet ristretto xarchiver thunar-archive-plugin)

# Never let this upgrade anything. A newer labwc or wlroots would not match Henge's patched copy.
install_packages() {
    local missing plan upgrades
    mapfile -t missing < <(pacman -T "${packages[@]}" || true)
    if [[ -z ${missing[*]} ]]; then echo "Packages are already installed."; return; fi
    plan=$(pacman -S --print --print-format %n "${missing[@]}") || return 1
    upgrades=$(grep -Fxf <(pacman -Qq) <<< "$plan" || true)
    if [[ -n $upgrades ]]; then
        echo "Stopped: installing XFCE would replace installed packages:" $upgrades
        return 1
    fi
    sudo pacman -S --noconfirm --noprogressbar "${missing[@]}"
}

check_libraries() {
    local bad
    bad=$({ ldd /usr/bin/{xfce4-session,xfce4-panel,xfdesktop,xfsettingsd,xfce4-terminal,nm-applet} \
            /usr/lib/xfce4/panel/plugins/*.so
        /usr/lib/ld-linux-aarch64.so.1 --library-path /usr/local/lib/henge --list /usr/bin/labwc; } 2>&1 | grep 'not found' || true)
    if [[ -n $bad ]]; then echo "Missing libraries:" "$bad"; return 1; fi
}

# The Rove theme, fonts and wallpapers, when the brand folder came along next to this one.
install_brand() {
    local brand=$here/../brand xfconf=$share/xdg/xfce4/xfconf/xfce-perchannel-xml colors
    [[ -d $brand/themes/Rove ]] || return 0
    sudo mkdir -p /usr/share/themes /usr/share/xfce4/terminal/colorschemes /usr/share/fonts/rove
    sudo cp -r "$brand"/themes/* /usr/share/themes/
    sudo cp "$brand"/xfce4-terminal/colorschemes/* /usr/share/xfce4/terminal/colorschemes/
    sudo cp "$brand"/fonts/* /usr/share/fonts/rove/
    fc-cache
    for shade in dark light; do
        sudo install -Dm644 "$brand/wallpapers/rove-$shade-landscape.png" "/usr/share/backgrounds/rove/$shade.png"
    done
    # xfce4-terminal stores colours, not the name of a scheme: ColorForeground becomes color-foreground.
    colors=$(sed -nE '/^(Color|TabActivityColor)/{
        s/([a-z])([A-Z])/\1-\2/g; s/^([^=]*)=/\L\1=/
        /=(TRUE|FALSE)$/{ s/^([^=]*)=(.*)$/  <property name="\1" type="bool" value="\L\2"\/>/p; b }
        s/^([^=]*)=(.*)$/  <property name="\1" type="string" value="\2"\/>/p }' "$brand/xfce4-terminal/colorschemes/Rove.theme")
    { grep -v '^</channel>' "$here/xfce/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml"; echo "$colors"; echo '</channel>'; } |
        sudo tee "$xfconf/xfce4-terminal.xml" > /dev/null
}

use_stock_look() {
    local xfconf=$share/xdg/xfce4/xfconf/xfce-perchannel-xml
    sudo sed -i -e '/<name>Rove<\/name>/d' -e 's|<cornerRadius>20<|<cornerRadius>8<|' \
        -e 's|name="Schibsted Grotesk" size="11"|name="Noto Sans" size="10"|' "$share/labwc/rc.xml"
    sudo sed -i -e 's|"Rove"|"Adwaita-dark"|' -e 's|Schibsted Grotesk 11|Noto Sans 10|' \
        -e 's|Geist Mono 11|JetBrainsMono Nerd Font 11|' "$xfconf"/{xsettings,xfce4-terminal}.xml
    sudo sed -i 's|/usr/share/backgrounds/rove/dark.png|/usr/share/backgrounds/xfce/xfce-blue.jpg|' "$xfconf/xfce4-desktop.xml"
}

main() {
    ((EUID != 0)) || { echo "Run this as arch, not root."; return 1; }
    sudo -n true
    # The package list from the last sync matches the installed libraries, so refresh it only if needed.
    for try in 1 2 3; do
        if install_packages; then break; fi
        ((try < 3)) || return 1
        sudo pacman -Sy --noprogressbar
    done
    check_libraries

    sudo install -Dm755 "$here/rove-session" /usr/local/bin/rove-session
    sudo install -Dm755 "$here/sessions/xfce" /usr/local/lib/rove/sessions/xfce
    sudo mkdir -p "$share"
    sudo cp -rT "$here/xfce" "$share"
    install_brand
    if [[ -d /usr/share/themes/Rove ]]; then sudo rm -f "$share/labwc/themerc-override"; else use_stock_look; fi
    # Later upgrades must not replace the two packages Henge's patched wlroots is built against.
    if ! grep -q '^IgnorePkg.*labwc' /etc/pacman.conf; then
        sudo sed -i '/^\[options\]/a # Henge has a patched build of these. See Rove guest/README.md.\nIgnorePkg = labwc wlroots0.20' /etc/pacman.conf
    fi

    mkdir -p ~/.config/rove
    echo xfce > ~/.config/rove/desktop
    # The console login on tty1 starts the desktop from this file. Henge's boot overlay does not touch it.
    # henge-session itself stays as it is: the overlay checks its checksum.
    sed -i 's|/usr/local/bin/henge-session|/usr/local/bin/rove-session|' ~/.bash_profile
    grep -q '^ *[^#]*/usr/local/bin/rove-session' ~/.bash_profile ||
        { echo "~/.bash_profile does not start henge-session, so the boot desktop was not changed."; return 1; }
    pacman -Q xfce4-session xfce4-panel xfdesktop labwc wlroots0.20
    echo "XFCE is installed. Restart the guest to start it."
}

log=~/Shared/rove-xfce.txt
[[ -w ~/Shared ]] || log=~/rove-xfce.txt
set +e
(set -e; main) > >(tee "$log") 2>&1
status=$?
wait
echo "exit $status" | tee -a "$log"
exit "$status"
