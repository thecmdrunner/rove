#!/bin/bash
# Removes the tiling window manager: Hyprland, sway, Omarchy's shell and settings, and what only they need.
#   remove-tiling.sh        print what would be removed and kept, and change nothing
#   remove-tiling.sh --yes  do it. Works only from the XFCE desktop.
# Log: ~/Shared/rove-remove-tiling.txt
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

tiling=(hyprland hyprland-guiutils hyprpicker hyprsunset hyprpm hyprland-preview-share-picker
    xdg-desktop-portal-hyprland omarchy-hyprland-titlebars sway uwsm quickshell greetd greetd-agreety plymouth qtengine omasnap
    omarchy omarchy-settings omarchy-screensaver omarchy-nvim omarchy-power-profiles-daemon
    omarchy-speedtest omarchy-themes-backgrounds omarchy-themes-intros)

# Packages Henge or everyday use depends on that pacman may only know as somebody's dependency.
# Everything else that was installed by name stays anyway.
keep=(
    # Henge: the recovery desktop, the panel's buttons, clipboard, screenshots, video and GPU
    labwc wlroots0.20 seatd swaybg gtk3 gtk-layer-shell fuzzel foot thunar mousepad grim slurp wl-clipboard
    xorg-xwayland ffmpeg jq patch mesa mesa-utils libglvnd vulkan-icd-loader vulkan-tools libva-utils wayland-utils
    adwaita-cursors adwaita-icon-theme gnome-themes-extra ttf-dejavu
    # XFCE
    xfce4-session xfce4-panel xfdesktop xfce4-settings xfce4-terminal xfce4-whiskermenu-plugin polkit-gnome
    xdg-desktop-portal xdg-desktop-portal-gtk xdg-user-dirs xdg-utils xdg-terminal-exec gvfs udisks2 upower
    # System and network
    networkmanager openssh curl wget sudo polkit rtkit avahi omarchy-keyring archlinuxarm-keyring pacman-contrib
    pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber alsa-utils libpulse libsecret gnome-keyring
    # What the operator installed or works with
    tailscale chromium firefox ttf-liberation git python perl neovim tmux gum inotify-tools fakeroot
    noto-fonts noto-fonts-emoji adwaita-fonts ttf-jetbrains-mono-nerd-basic qt6-wayland
)

# Settings that only the tiling desktop read. They move to the backup folder.
configs=(.config/hypr .config/omarchy .config/uwsm .config/hyprland-mimeapps.list .config/hyprland-preview-share-picker
    .config/xdg-desktop-portal/hyprland-portals.conf .config/qtengine .cache/omarchy-titlebars)
# Henge's private Hyprland build, and the title bar plugin compiled for it. No package owns these.
leftovers=(/usr/local/lib/henge/omarchy /usr/lib/omarchy-hyprland-titlebars/titlebars.so)
hooks=(/etc/pacman.d/hooks/01-henge-desktop.hook /etc/pacman.d/hooks/99-henge-desktop.hook)

installed() { comm -12 <(printf '%s\n' "$@" | sort -u) <(pacman -Qq | sort -u); }

# Launchers in ~/.local/share/applications that run a command which goes away with Omarchy.
launchers() { grep -lsE '^Exec=omarchy-' ~/.local/share/applications/*.desktop || true; }

plan() {
    local db=$1
    pacman --dbpath "$db" -Rs --print --print-format '%n %v' "${targets[@]}" | sort
}

show() { sed 's/^/  /' | column -c 110; }

remove() {
    local backup file rel url name
    backup=~/rove-backup-$(date +%Y-%m-%d)
    [[ ! -e $backup ]] || backup+=-$(date +%H%M%S)
    mkdir -p "$backup"
    pacman -Qqe > "$backup/packages-installed-by-name.txt"
    printf '%s\n' "$removal" > "$backup/packages-removed.txt"

    sudo pacman -D --asexplicit "${kept[@]}" > /dev/null
    # This comes first so that nothing in the home folder has changed if pacman refuses.
    # Henge's own pacman hook releases the files its boot overlay mounted over Omarchy's.
    sudo pacman -Rs --noconfirm --noprogressbar "${targets[@]}"
    for file in "${hooks[@]}"; do
        if [[ -e $file ]]; then cp "$file" "$backup/"; sudo rm -f "$file"; fi
    done

    # Omarchy's shell files put ~/.local/bin (Codex) on PATH and set the prompt.
    sudo install -Dm644 "$here/bashrc" /usr/local/share/rove/bashrc
    for file in .bashrc .config/chromium-flags.conf .config/chrome-flags.conf; do
        if [[ -e ~/$file ]]; then install -Dm644 ~/"$file" "$backup/$file"; fi
    done
    sed -i -e 's|^\[\[ -r /usr/share/omarchy/default/bash/env-bootstrap \]\].*|[[ -r /usr/local/share/rove/bashrc ]] \&\& source /usr/local/share/rove/bashrc|' \
        -e '/^source "$OMARCHY_PATH\/default\/bash\/rc"$/d' \
        -e '/^# Omarchy environment (OMARCHY_PATH/d; /^# All the default Omarchy aliases/d; /^# (don.t mess with these directly/d' ~/.bashrc
    # Chromium shows an error at every start when an extension folder is missing.
    for file in ~/.config/chromium-flags.conf ~/.config/chrome-flags.conf; do
        if [[ -e $file ]]; then sed -i '\|^--load-extension=/usr/share/omarchy/|d' "$file"; fi
    done
    # Web shortcuts keep working in the default browser. The rest have no command left to run.
    while read -r file; do
        [[ -n $file ]] || continue
        rel=${file#"$HOME"/}
        install -Dm644 "$file" "$backup/$rel"
        name=$(basename "$file")
        if url=$(sed -n 's/^Exec=omarchy-launch-webapp \(.*\)/\1/p' "$file") && [[ -n $url ]]; then
            sed -i 's/^Exec=omarchy-launch-webapp /Exec=xdg-open /' "$file"
        elif [[ $name == Herdr.desktop ]]; then
            sed -i 's/^Exec=.*/Exec=foot herdr/' "$file"
        elif [[ $name == 'Activity Monitor.desktop' ]]; then
            sed -i 's/^Exec=.*/Exec=foot btop/' "$file"
        else
            rm "$file"
        fi
    done < <(launchers)

    for file in "${configs[@]}"; do
        if [[ -e ~/$file ]]; then mkdir -p "$(dirname "$backup/$file")"; mv ~/"$file" "$backup/$file"; fi
    done
    for file in "${leftovers[@]}"; do
        if [[ -e $file ]]; then mkdir -p "$backup/system"; sudo mv "$file" "$backup/system/"; fi
    done
    sudo chown -R "$(id -u):$(id -g)" "$backup"
    systemctl --user daemon-reload || true

    echo
    echo "Removed. Settings and the package list are in $backup"
    pacman -Q "${kept[@]}" > /dev/null
    sudo -n true
    file=$(pacman -Qkq 2>/dev/null | grep -vE '/etc/|/usr/share/(doc|man|locale)' | head -5 || true)
    if [[ -n $file ]]; then echo "Packaged files that are missing now:" "$file"; fi
    if grep -n omarchy ~/.bashrc; then echo "The lines above in ~/.bashrc still point at Omarchy. Remove them by hand."; fi
}

main() {
    ((EUID != 0)) || { echo "Run this as arch, not root."; return 1; }
    if [[ $mode == --yes ]] &&
        { [[ ${XDG_CURRENT_DESKTOP:-} != XFCE ]] || ! pgrep -u "$UID" -x xfce4-session > /dev/null || pgrep -x Hyprland > /dev/null; }; then
        echo "Stopped: open a terminal in the XFCE desktop and run this there."
        return 1
    fi
    mapfile -t targets < <(installed "${tiling[@]}")
    mapfile -t kept < <(installed "${keep[@]}")
    if [[ -z ${targets[*]} ]]; then echo "The tiling packages are already gone."; return; fi

    # Work out the exact list on a copy of the package database.
    db=$(mktemp -d)
    trap 'sudo rm -rf "$db"' EXIT
    cp -r /var/lib/pacman/local "$db/"
    ln -s /var/lib/pacman/sync "$db/sync"
    sudo pacman --dbpath "$db" -D --asexplicit "${kept[@]}" > /dev/null
    removal=$(plan "$db")
    echo "Packages to remove ($(wc -l <<< "$removal")):"
    show <<< "$removal"
    echo "Packages kept on purpose:"
    printf '%s\n' "${kept[@]}" | show
    echo "Moved to ~/rove-backup-<date>:"
    { for f in "${configs[@]}"; do if [[ -e ~/$f ]]; then echo "~/$f"; fi; done
      for f in "${leftovers[@]}"; do if [[ -e $f ]]; then echo "$f"; fi; done; } | sed 's/^/  /'
    echo "Edited, with a copy in the backup: ~/.bashrc, ~/.config/chromium-flags.conf, and these launchers:"
    launchers | sed 's|.*/||' | show
    if [[ $mode != --yes ]]; then echo "Nothing was changed. Run again with --yes to do this."; return; fi
    remove
}

mode=${1:-}
[[ -z $mode || $mode == --yes ]] || { sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 2; }
log=~/Shared/rove-remove-tiling.txt
[[ -w ~/Shared ]] || log=~/rove-remove-tiling.txt
set +e
(set -e; main) > >(tee "$log") 2>&1
status=$?
wait
echo "exit $status" | tee -a "$log"
exit "$status"
