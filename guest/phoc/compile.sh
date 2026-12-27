#!/bin/bash
# Runs in the container that build.sh starts. /src: this folder. /henge: a henge-ngx
# checkout. /downloads: verified sources. /out: results.
set -euo pipefail
mkdir /tmp/build
cd /tmp/build
tar -xf /downloads/phoc-0.59.0.tar.xz
cd phoc-0.59.0
patch -p1 < /src/phoc-henge.patch

# The release bundles a plain wlroots 0.20.2. Add Phoc's own patches as the
# Arch package does, then Henge's.
cd subprojects/wlroots-0.20.x
for name in text-input-v2/0001-text-input-v3-Introduce-version \
    text-input-v2/0002-text-input-Add-version-2-events \
    text-input-v2/0003-text-input-v3-Add-version-2-requests \
    text-input-v2/0004-text-input-v3-Bump-protocol-version-to-2 \
    0001-Revert-layer-shell-error-on-0-dimension-without-anch; do
    patch -p1 < "../packagefiles/wlroots/$name.patch"
done
patch -p1 < /henge/tools/arch/wlroots.patch
cp /henge/tools/arch/{henge-composite.c,metal-device.h,metal-wire.h} render/pixman/
cp /henge/tools/arch/{henge-output.h,metal-wire.h} backend/headless/
cd ../..

# prefix=/usr finds the schemas and data of the packaged Phoc of the same version.
meson setup out --prefix=/usr --buildtype=release --wrap-mode=nodownload \
    -Dtests=false -Dembed-wlroots=enabled -Dwlroots:default_library=static -Dwlroots:werror=false
ninja -C out -j "$JOBS" src/phoc
strip out/src/phoc

if ldd out/src/phoc | grep 'not found'; then exit 1; fi

# Start it on a stand-in for Henge's display, then rotate the screen. The frame
# must reach the display through Henge's compositor, at the size the host asked.
gcc -shared -fPIC -O2 -Wall -Wextra -Werror -I/henge/tools/arch -o /out/henge-stub.so /src/henge-stub.c
export HENGE_STUB=/tmp/stub XDG_RUNTIME_DIR=/tmp/stub GSETTINGS_BACKEND=memory
mkdir -m 700 /tmp/stub
frame() { od -An -tu4 -N16 /tmp/stub/frame | tr -s ' '; }
expect() {
    for _ in {1..50}; do
        read -r width height frames rejected <<< "$(frame)" || true
        if [[ $width == "$1" && $height == "$2" && $frames -gt ${3:-0} && $rejected == 0 ]]; then
            echo "Henge display: ${width}x$height, $frames frames"
            return
        fi
        sleep 0.2
    done
    echo "Henge display: expected $1x$2, got '$(frame)'" >&2
    cat /tmp/stub/log >&2
    exit 1
}
LD_PRELOAD=/out/henge-stub.so WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_HEADLESS_OUTPUTS=1 \
    out/src/phoc -v > /tmp/stub/log 2>&1 &
sleep 1
expect 2752 2064
echo '1032 1376 2' > /tmp/stub/size
expect 2064 2752 "$frames"
grep 'Henge Metal compositor' /tmp/stub/log
kill %1
wait || true

root=/tmp/root/usr/local/lib/rove/phoc
install -Dm755 out/src/phoc "$root/bin/phoc"
install -Dm644 LICENSES/GPL-3.0-or-later.txt "$root/licenses/phoc.txt"
install -Dm644 subprojects/wlroots-0.20.x/LICENSE "$root/licenses/wlroots.txt"
install -Dm644 /henge/LICENSE "$root/licenses/henge.txt"
{
    echo "phoc 0.59.0, bundled wlroots 0.20.2, henge-ngx $HENGE_COMMIT"
    echo; echo "Built with:"
    find /var/lib/pacman/local -maxdepth 1 -printf '%f\n' | grep -E '^(gcc|glibc|libdisplay-info|libinput|pixman|wayland)-[0-9]' | sort
    echo; echo "Needs:"; readelf -d "$root/bin/phoc" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'
} > "$root/BUILD"
tar --sort=name --owner=0 --group=0 --mtime=@0 -C /tmp/root -cf - usr | zstd -19 -q -f -o /out/rove-phoc.tar.zst
cat "$root/BUILD"
