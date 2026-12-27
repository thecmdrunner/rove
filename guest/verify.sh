#!/bin/bash
# Checks the running desktop from inside Linux and writes ~/Shared/rove-verify.txt.
#   verify.sh DESKTOP [--touch] [--no-tiling] [--plant]
# DESKTOP is hyprland, xfce or phosh. --touch and --no-tiling require those steps to be done.
# --plant adds a check that must fail, to prove a failure is reported. Exit code: the number of failed checks.
want=$1; shift; opts=" $* "
out=~/Shared/rove-verify.txt; pass=0; fail=0; ran=0
check() { # NAME COMMAND...: passes when the command does. Its last line of output is the evidence.
    local name=$1 text; shift; ran=$((ran + 1))
    if text=$(timeout 40 "$@" 2>&1); then pass=$((pass + 1)); printf 'PASS  %-22s %s\n' "$name" "$(tail -n1 <<<"$text" | cut -c1-110)"
    else fail=$((fail + 1)); printf 'FAIL  %-22s %s\n' "$name" "$(tail -n1 <<<"$text" | cut -c1-110)"; fi
}
runs() { check "$1" pgrep -xf "$2"; }
: > "$out" || exit 1
{
echo "desktop=$want options=$opts $(date '+%F %T %Z') up $(awk '{print int($1)}' /proc/uptime)s"
case $want in
    hyprland) runs compositor '.*/Hyprland( .*)?'; runs shell '.*quickshell .*' ;;
    xfce) runs compositor '([^ ]*ld-linux[^ ]* .* )?([^ ]*/)?labwc( .*)?'; runs panel '([^ ]*/)?xfce4-panel( .*)?'; runs wallpaper '([^ ]*/)?xfdesktop( .*)?' ;;
    phosh) runs compositor '([^ ]*ld-linux[^ ]* .* )?([^ ]*/)?phoc( .*)?'; runs shell '([^ ]*/)?phosh( .*)?' ;;
esac
runs henge-helper '([^ ]*/)?henge-helper( .*)?'
# Text is put back afterwards. Anything else, such as an image, would be lost, so the check leaves it alone.
if [[ -z $(wl-paste -l 2>/dev/null) || $(wl-paste -l 2>/dev/null) == *text/plain* ]]; then
    check clipboard bash -o pipefail -c 'old=$(wl-paste -n -t text 2>/dev/null); m=rove-$RANDOM; wl-copy "$m" >/dev/null 2>&1; sleep .3; got=$(wl-paste -n); printf %s "$old" | wl-copy >/dev/null 2>&1; [ "$got" = "$m" ] && echo "round trip"'
else echo "SKIP  clipboard              it holds something other than text"
fi
check screenshot bash -o pipefail -c 'f=~/Shared/rove-screen.png; rm -f $f; grim $f && file -b $f'
check gpu bash -o pipefail -c 'vulkaninfo --summary 2>/dev/null | grep -m1 "deviceName.*Apple"'
check network curl -fsS -m 15 -o /dev/null -w 'HTTP %{http_code} in %{time_total}s' https://archlinux.org
check tailscale bash -o pipefail -c 'systemctl is-active tailscaled >/dev/null && tailscale status --json | jq -er "select(.BackendState==\"Running\") | .BackendState"'
check shared-folder bash -o pipefail -c 't=~/Shared/.rove-$$; echo ok > $t && cat $t && rm $t && findmnt -n -o FSTYPE -T ~/Shared'
check sound bash -o pipefail -c 'wpctl status | grep -m1 -A4 "Sinks:" | grep -E "[0-9]+\."'
check memory bash -o pipefail -c 'awk "/MemTotal/{printf \"%.1f GB\n\", \$2/1048576; exit(\$2<1.5*1048576)}" /proc/meminfo'
for c in codex opencode chromium firefox foot; do check "$c" bash -lc "export PATH=\$HOME/.local/bin:\$HOME/.opencode/bin:\$PATH; $c --version"; done
check system-units bash -o pipefail -c 'n=$(systemctl --failed --no-legend | tee /dev/stderr | wc -l); echo "$n failed"; [ "$n" = 0 ]'
check user-units bash -o pipefail -c 'n=$(systemctl --user --failed --no-legend | tee /dev/stderr | wc -l); echo "$n failed"; [ "$n" = 0 ]'
[[ $opts == *--touch* ]] && check touchscreen bash -o pipefail -c 'grep -iB1 -A8 "Name=.*touch" /proc/bus/input/devices | grep -m1 Name'
[[ $opts == *--no-tiling* ]] && check tiling-removed bash -o pipefail -c 'p=$(pacman -Qq | grep -E "^(hyprland|hyprland-guiutils|omarchy|omarchy-settings|quickshell)$" | tr "\n" " "); r=$(pgrep -x Hyprland); echo "packages: ${p:-none} process: ${r:-none}"; [ -z "$p$r" ]'
[[ $opts == *--plant* ]] && check planted-failure bash -o pipefail -c 'echo "this must fail"; false'
echo "ran $ran, passed $pass, failed $fail"
echo END
} > "$out" 2>/dev/null
exit "$fail"
