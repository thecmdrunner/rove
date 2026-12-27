#!/bin/bash
# Gives Rove's XFCE desktop the look and default apps of Manjaro's XFCE edition. Run in the guest as arch, after
# install-xfce.sh. Safe to run again, and running it again is how Manjaro's packages get their updates.
#   install-manjaro.sh             the look, the small default apps and Pamac
#   install-manjaro.sh --full      also the big ones: office, mail, media, extra fonts and wallpapers
#   install-manjaro.sh --no-pamac  leave out Pamac, which is built from source here
# Manjaro's packages come from Manjaro's mirror and must be signed by Manjaro. pacman never gets a Manjaro repository.
# Nothing already installed is upgraded. Log: ~/Shared/rove-manjaro.txt
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
mirror=${MANJARO_MIRROR:-https://mirrors.manjaro.org/repo}/stable
cache=$HOME/.cache/rove-manjaro
base=/usr/local/share/rove
layer=$base/themes/manjaro
full= pamac=yes
for option; do
    case $option in
        --full) full=yes ;;
        --no-pamac) pamac= ;;
        *) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2 ;;
    esac
done

# From Manjaro. All of them hold only data or scripts, no x86 programs.
from_manjaro=(manjaro-xfce-settings manjaro-base-skel manjaro-icons matcha-gtk-theme papirus-maia-icon-theme
    breeze-cursors5 illyria-wallpaper manjaro-wallpapers-18.0 kvantum-theme-matcha
    manjaro-zsh-config ttf-meslo-nerd-font-powerlevel10k manjaro-hello menulibre)
# From Arch Linux ARM: what those need, then the edition's small apps.
from_arch=(noto-fonts noto-fonts-emoji ttf-hack-nerd papirus-icon-theme breeze-cursors kvantum kvantum-qt5 qt5ct qt6ct xcape
    zsh zsh-autosuggestions zsh-completions zsh-history-substring-search zsh-syntax-highlighting
    mousepad ristretto evince parole audacious engrampa galculator gcolor3 catfish mugshot htop inxi
    tumbler ffmpegthumbnailer poppler-glib thunar-archive-plugin thunar-media-tags-plugin thunar-volman
    xfce4-taskmanager xfce4-screenshooter xfce4-pulseaudio-plugin xfce4-whiskermenu-plugin xfce4-clipman-plugin
    xfce4-battery-plugin xfce4-cpugraph-plugin xfce4-dict xfce4-fsguard-plugin xfce4-genmon-plugin
    xfce4-mount-plugin xfce4-netload-plugin xfce4-notes-plugin xfce4-smartbookmark-plugin
    xfce4-systemload-plugin xfce4-time-out-plugin xfce4-timer-plugin xfce4-verve-plugin xfce4-weather-plugin
    gnome-menus gtksourceview3 python-gobject python-psutil python-xdg)
if [[ $full ]]; then
    from_manjaro+=(wallpapers-2018 wallpapers-juhraya)
    from_arch+=(libreoffice-still thunderbird gimp xfburn yelp gparted noto-fonts-cjk noto-fonts-extra
        ttf-droid ttf-inconsolata ttf-indic-otf ttf-liberation gst-libav gst-plugins-good gst-plugins-bad gst-plugins-ugly)
fi
# These make the system what it is. The last step proves that none of them changed.
identity=(pacman pacman-mirrorlist archlinuxarm-keyring omarchy-keyring filesystem glibc systemd labwc wlroots0.20)

tmp=$(mktemp -d)
trap 'rm -rf "${tmp:?}"' EXIT
failed=0
# Call this only as a plain command: bash ignores set -e inside anything joined with && or ||, or tested by if.
step() { # NAME FUNCTION: runs it and reports the result
    local status
    echo "== $1"
    set +e
    (trap - EXIT; set -e; "$2")
    status=$?
    if ((status == 0)); then echo "PASS  $1"; else echo "FAIL  $1"; failed=$((failed + 1)); fi
}
need() { # NAME FUNCTION: a step that later ones depend on
    if ((failed)); then echo "SKIP  $1"; else step "$@"; fi
}

preflight() {
    ((EUID != 0)) || { echo "Run this as arch, not root."; return 1; }
    [[ $(uname -m) == aarch64 ]] || { echo "This is for the aarch64 guest."; return 1; }
    grep -q '/usr/local/share/rove/theme' /usr/local/lib/rove/sessions/xfce 2>/dev/null ||
        { echo "Run the current install-xfce.sh first."; return 1; }
    sudo -n true
    fingerprint > "$tmp/before"
}
fingerprint() {
    pacman -Q "${identity[@]}" 2>/dev/null | sort || true
    sha256sum /etc/os-release /etc/pacman.conf
}

# Prints "name version repo filename sha256" for every package in one of Manjaro's lists.
read_db() {
    bsdtar -xOf "$1" '*/desc' | awk -v repo="$2" '
        function out() { if (name) print name, version, repo, file, sum }
        /^%FILENAME%$/ { out(); name = ""; getline file }
        /^%NAME%$/ { getline name } /^%VERSION%$/ { getline version } /^%SHA256SUM%$/ { getline sum }
        END { out() }'
}

find_packages() {
    local repo name line
    mkdir -p "$cache"
    for repo in core extra; do
        curl -fsSL --retry 3 -m 120 -o "$tmp/$repo.db" "$mirror/$repo/x86_64/$repo.db"
        read_db "$tmp/$repo.db" "$repo" >> "$tmp/index"
    done
    for name in manjaro-keyring "${from_manjaro[@]}"; do
        line=$(awk -v n="$name" '$1 == n' "$tmp/index")
        [[ -n $line ]] || { echo "Manjaro has no package called $name."; return 1; }
        [[ $line == *-any.pkg.tar.* ]] || { echo "$name is built for x86_64, so it cannot run here."; return 1; }
        if pacman -Si "$name" > /dev/null 2>&1; then
            echo "Arch Linux ARM has its own $name now. Take it from there."; return 1
        fi
        echo "$line" >> "$tmp/wanted"
    done
    echo "$((${#from_manjaro[@]})) packages, from $mirror"
}

download() {
    local name version repo file sum part
    while read -r name version repo file sum; do
        for part in "$file" "$file.sig"; do
            if [[ ! -s $cache/$part ]]; then printf '%s\0%s\0' "$cache/$part" "$mirror/$repo/x86_64/$part"; fi
        done
    done < "$tmp/wanted" > "$tmp/fetch"
    if [[ ! -s $tmp/fetch ]]; then echo "Everything is in $cache already."; return; fi
    xargs -0 -n2 -P6 sh -c 'curl -fsSL --retry 3 -m 600 -o "$1.part" "$2" && mv "$1.part" "$1"' _ < "$tmp/fetch"
    du -shL "$cache"
}

# The keys come from Manjaro's keyring package, but only the fingerprints in trusted-keys count.
check_signatures() {
    local name version repo file sum info status keys bad=0
    mkdir -m700 "$tmp/gnupg"
    file=$(awk '$1 == "manjaro-keyring" { print $4 }' "$tmp/wanted")
    bsdtar -xOf "$cache/$file" usr/share/pacman/keyrings/manjaro.gpg |
        gpg --homedir "$tmp/gnupg" -q --import 2> /dev/null || true
    mapfile -t keys < <(grep -v '^#' "$here/manjaro/trusted-keys")
    gpg --homedir "$tmp/gnupg" --export "${keys[@]}" > "$tmp/trusted.gpg" 2> /dev/null
    [[ -s $tmp/trusted.gpg ]] || { echo "None of the keys in trusted-keys are in Manjaro's keyring."; return 1; }
    while read -r name version repo file sum; do
        # gpgv must succeed as well: it also prints GOODSIG next to an error.
        status=$(gpgv --status-fd 1 --keyring "$tmp/trusted.gpg" "$cache/$file.sig" "$cache/$file" 2> /dev/null) || status=
        info=$(bsdtar -xOf "$cache/$file" .PKGINFO 2> /dev/null || true)
        if ! grep -q '^\[GNUPG:\] GOODSIG' <<< "$status"; then echo "Bad or unknown signature: $file"
        elif [[ $(sha256sum < "$cache/$file") != "$sum "* ]]; then echo "Wrong checksum: $file"
        elif ! grep -qx "pkgname = $name" <<< "$info" || ! grep -qx "pkgver = $version" <<< "$info"; then
            echo "Not $name $version inside: $file"
        else continue; fi
        rm -f "${cache:?}/${file:?}" "${cache:?}/${file:?}.sig" # the next run downloads it again
        bad=1
    done < "$tmp/wanted"
    ((bad == 0)) || return 1
    echo "$(wc -l < "$tmp/wanted") signatures are good."
}

# A newer labwc, wlroots or Qt under running programs is trouble, so this refuses to replace anything.
install_arch() {
    local missing plan upgrades
    mapfile -t missing < <(pacman -T "${from_arch[@]}" || true)
    if [[ -z ${missing[*]} ]]; then echo "Already installed."; return; fi
    plan=$(pacman -S --print --print-format %n "${missing[@]}") || return 1
    upgrades=$(grep -Fxf <(pacman -Qq) <<< "$plan" || true)
    if [[ -n $upgrades ]]; then
        echo "Stopped: this would replace installed packages:" $upgrades
        echo "Update the system with sudo pacman -Syu, then run this again."
        return 1
    fi
    sudo pacman -S --noconfirm --noprogressbar "${missing[@]}"
}
arch_packages() {
    # In an if, so a failed command does not end install_arch by itself. It returns the status of its last one.
    if install_arch; then return; fi
    echo "Trying again with a fresh package list."
    sudo pacman -Sy --noprogressbar
    install_arch
}

build() { # FOLDER: builds manjaro/FOLDER/PKGBUILD and installs it, unless this version is there
    local name version
    # shellcheck disable=SC1090
    read -r name version < <(. "$here/manjaro/$1/PKGBUILD"; echo "$pkgname ${epoch:+$epoch:}$pkgver-$pkgrel")
    if [[ $(pacman -Q "$name" 2> /dev/null) == "$name $version" ]]; then echo "$name $version is installed."; return; fi
    rm -rf "${cache:?}/build" # not /tmp, which may be small or refuse to run programs
    mkdir -p "$cache/build"
    cp "$here/manjaro/$1/PKGBUILD" "$cache/build/"
    cd "$cache/build"
    PKGDEST=$PWD SRCDEST=$PWD makepkg --syncdeps --rmdeps --noconfirm --noprogressbar
    sudo pacman -U --noconfirm --noprogressbar ./"$name"-*.pkg.tar.*
    rm -rf "${cache:?}/build"
}
prompt() { build zsh-theme-powerlevel10k; }
pamac() { build pamac; }

manjaro_packages() {
    local name version repo file sum have files=()
    mkdir "$tmp/install"
    while read -r name version repo file sum; do
        have=$(pacman -Q "$name" 2> /dev/null | cut -d' ' -f2 || true)
        # An old mirror must not take a package back to an older version.
        if [[ $name == manjaro-keyring ]] || { [[ $have ]] && (($(vercmp "$have" "$version") >= 0)); }; then continue; fi
        # Without its .sig next to it: pacman does not have Manjaro's keys, and the signatures were checked above.
        ln -s "$cache/$file" "$tmp/install/"
        files+=("$tmp/install/$file")
    done < "$tmp/wanted"
    if ((${#files[@]} == 0)); then echo "Already up to date."; return; fi
    # pacman refuses a package that would overwrite a file of another one.
    sudo pacman -U --noconfirm --noprogressbar "${files[@]}"
}

defaults() {
    sudo python3 "$here/manjaro/make-defaults.py" /etc/skel "$layer/xdg"
    sudo install -Dm644 -t "$layer/xdg" "$here/manjaro/mimeapps.list"
    sudo install -Dm644 -t "$layer/labwc" "$here"/manjaro/labwc/{rc.xml,environment}
    sudo install -Dm644 -t "$layer" "$here"/manjaro/{path.zsh,appearance.conf}
    sudo install -Dm644 -t "$layer/terminal" "$here"/manjaro/terminal/{dark,light}.theme
    sudo python3 "$here/manjaro/make-titlebar.py" "$here/manjaro/labwc/themerc" /usr/local/share/themes
    # A second run keeps the theme the user chose.
    if [[ ! -e /usr/local/bin/rove-theme ]]; then sudo ln -sfnT themes/manjaro "$base/theme"; fi
    sudo install -Dm755 "$here/manjaro/rove-theme" /usr/local/bin/rove-theme
    xmllint --noout "$layer"/labwc/rc.xml "$layer"/xdg/xfce4/xfconf/xfce-perchannel-xml/*.xml
    rove-theme
}

# The only file this adds to the home folder. Without one, zsh starts by asking setup questions.
shell_setup() {
    if [[ -e ~/.zshrc ]]; then echo "Kept your ~/.zshrc."
    else { cat /etc/skel/.zshrc; echo "[[ -r $layer/path.zsh ]] && source $layer/path.zsh"; } > ~/.zshrc; fi
    zsh --version
}

# What the user changed in Settings wins over Manjaro's look. Name it, so a look that stays the same is no mystery.
report_own_settings() {
    local dir=~/.config/xfce4/xfconf/xfce-perchannel-xml channel found
    for channel in xsettings xfce4-panel xfce4-desktop xfce4-terminal; do
        [[ -e $dir/$channel.xml ]] || continue
        found=$(grep -oE 'name="(ThemeName|IconThemeName|FontName|CursorThemeName|plugin-ids|last-image|color-[a-z-]+)" type="[a-z]+"' "$dir/$channel.xml" |
            grep -v '"empty"' | cut -d'"' -f2 | sort -u | tr '\n' ' ' || true)
        if [[ -n $found ]]; then echo "Your own setting hides Manjaro's in $channel: $found"; fi
    done
    if [[ -e ~/.config/rove/labwc/rc.xml ]]; then echo "Your own ~/.config/rove/labwc hides Manjaro's title bars."; fi
}

verify() {
    local bad=0 file wallpaper xfconf=$layer/xdg/xfce4/xfconf/xfce-perchannel-xml
    fingerprint > "$tmp/after"
    diff "$tmp/before" "$tmp/after" || { echo "A base package, os-release or pacman.conf changed."; bad=1; }
    if grep -i manjaro /etc/os-release /etc/pacman.conf /etc/pacman.d/mirrorlist; then
        echo "The base system claims to be Manjaro, or uses its repositories."; bad=1
    fi
    pacman -T "${from_arch[@]}" "${from_manjaro[@]}" zsh-theme-powerlevel10k || { echo "These packages are missing."; bad=1; }
    wallpaper=$(xmllint --xpath 'string(//property[@name="monitorHEADLESS-1"]//property[@name="last-image"]/@value)' "$xfconf/xfce4-desktop.xml")
    # shellcheck disable=SC1090
    . "$layer/appearance.conf"
    for file in "$wallpaper" "$dark_wallpaper" "$light_wallpaper" "$dark_terminal" "$light_terminal" \
        /usr/share/themes/{"$dark_gtk","$light_gtk"}/gtk-3.0/gtk.css /usr/local/share/themes/{"$dark_wm","$light_wm"}/labwc/themerc \
        /usr/share/icons/{"$dark_icons","$light_icons","$dark_cursor","$light_cursor"}/index.theme \
        /usr/share/Kvantum/Matchama/Matchama.kvconfig /usr/share/icons/whiskermenu-manjaro.svg; do
        [[ -r $file ]] || { echo "Missing: $file"; bad=1; }
    done
    report_own_settings
    return "$bad"
}

main() {
    need "ready" preflight
    need "find Manjaro packages" find_packages
    need "download" download
    need "signatures" check_signatures
    need "Arch Linux ARM packages" arch_packages
    need "zsh prompt" prompt
    need "Manjaro packages" manjaro_packages
    need "desktop defaults" defaults
    need "zsh" shell_setup
    if ((failed)); then return; fi
    if [[ $pamac ]]; then step "Pamac" pamac; fi
    step "result" verify
    if ((failed == 0)); then echo "Restart the guest to see it. To go back to Rove's look: rove-theme rove"; fi
}

log=~/Shared/rove-manjaro.txt
[[ -w ~/Shared ]] || log=~/rove-manjaro.txt
date '+%F %T %Z' > "$log"
set +e
main > >(tee -a "$log") 2>&1
wait # for tee
printf '%s failed\nEND\n' "$failed" | tee -a "$log"
exit "$((failed > 0))"
