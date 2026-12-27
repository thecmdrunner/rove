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
    sudo sed -i -e '/<name>Rove<\/name>/d' -e 's|<cornerRadius>6<|<cornerRadius>8<|' \
        -e 's|name="Figtree" size="11"|name="Noto Sans" size="10"|' "$share/labwc/rc.xml"
    sudo sed -i -e 's|"Rove"|"Adwaita-dark"|' -e 's|Figtree 11|Noto Sans 10|' \
        -e 's|Geist Mono 11|JetBrainsMono Nerd Font 11|' "$xfconf"/{xsettings,xfce4-terminal}.xml
    sudo sed -i 's|/usr/share/backgrounds/rove/dark.png|/usr/share/backgrounds/xfce/xfce-blue.jpg|' "$xfconf/xfce4-desktop.xml"
}

# Linux stands still while the app is in the background, and its clock jumps ahead on return. systemd takes a pause of
# over 3 minutes for a hang and kills its own journald, logind and resolved, so turn that watchdog off for every service.
# The kernel takes it for a stuck CPU and logs pages of call traces, so turn those off too.
allow_pauses() {
    printf '[Service]\nWatchdogSec=0\n' | sudo install -Dm644 /dev/stdin /etc/systemd/system/service.d/rove-pause.conf
    echo 'w /sys/module/rcupdate/parameters/rcu_cpu_stall_suppress - - - - 1' |
        sudo install -Dm644 /dev/stdin /etc/tmpfiles.d/rove-pause.conf
    sudo systemctl daemon-reload
}

# The app shuts Linux down with the power key. Do not let a desktop take it.
keep_power_key() {
    sudo install -Dm644 /dev/stdin /etc/polkit-1/rules.d/50-rove-power-key.rules <<'END'
polkit.addRule(function(action, subject) {
    if (action.id == "org.freedesktop.login1.inhibit-handle-power-key") {
        return polkit.Result.NO;
    }
});
END
}

# Two kernel chores that wake an idle Linux about three times a second for nothing it needs, and a log that may grow to 4 GB.
save_power() {
    printf 'vm.compaction_proactiveness = 0\nvm.stat_interval = 10\n' | sudo install -Dm644 /dev/stdin /etc/sysctl.d/60-rove.conf
    printf '[Journal]\nSystemMaxUse=200M\n' | sudo install -Dm644 /dev/stdin /etc/systemd/journald.conf.d/rove.conf
}

# Browsers keep their encryption key in the GNOME keyring, which asks for its password after each start. Linux logs in by
# itself, so nothing can unlock it silently. A keyring without a password never asks. An existing locked one is set aside.
open_keyring() {
    local dir=~/.local/share/keyrings old
    old=$dir/Default_Keyring.keyring
    if [[ -f $old ]] && head -1 "$old" | grep -aqx '\[keyring\]'; then return 0; fi
    systemctl --user stop gnome-keyring-daemon.socket gnome-keyring-daemon.service 2>/dev/null || true
    pkill -u "$USER" -x gnome-keyring-d || true
    mkdir -p "$dir" && chmod 700 "$dir"
    if [[ -f $old ]]; then mv "$old" ~/.local/share/Default_Keyring.locked; fi
    printf '[keyring]\ndisplay-name=Default Keyring\nctime=0\nmtime=0\nlock-on-idle=false\nlock-after=false\n' > "$old"
    chmod 600 "$old"
    printf Default_Keyring > "$dir/default"
}

# Chrome and Chromium draw on the iPad's GPU with these. Without them they draw in software. The third keeps the sandbox of
# their GPU process, and there the video decoder does not work. Leave Firefox alone: it loses its text.
use_gpu_in_browsers() {
    local file flag
    for file in ~/.config/{chromium,chrome}-flags.conf; do
        if [[ -s $file && -n $(tail -c1 "$file") ]]; then echo >> "$file"; fi
        for flag in --use-angle=vulkan --render-node-override=/dev/dri/card0 \
            --gpu-sandbox-start-early --disable-accelerated-video-decode; do
            grep -qxe "$flag" "$file" 2> /dev/null || echo "$flag" >> "$file"
        done
    done
}

# Chrome raises the priority of the threads that draw and play sound, and lowers that of hidden tabs, so that a busy page
# does not hold up its video. By default Linux forbids the first, and then Chrome does neither. -10 is the most it asks
# for. It takes effect at the next login.
let_apps_draw_first() {
    echo "$USER - nice -10" | sudo install -Dm644 /dev/stdin /etc/security/limits.d/90-rove.conf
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

    allow_pauses
    save_power
    open_keyring
    keep_power_key
    # An earlier version could switch to a second desktop.
    sudo rm -rf /usr/share/applications/rove-switch-{phosh,xfce}.desktop /usr/local/bin/rove-desktop \
        /usr/local/lib/rove/sessions/phosh /usr/local/lib/rove/phoc
    rm -f ~/.config/rove/desktop
    use_gpu_in_browsers
    let_apps_draw_first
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
