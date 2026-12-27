#!/bin/bash
# Builds Phoc with Henge's Metal display and writes out/rove-phoc.tar.zst.
# Usage: build.sh <henge-ngx checkout>
#
# Henge's files stay in Henge's repository. They are GPL-2.0 and Phoc is
# GPL-3.0-or-later. See "License" in ../PHOSH.md before you share the binary.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
[[ $# == 1 && -f $1/tools/arch/wlroots.patch ]] || { sed -n '2,3s/^# //p' "$0" >&2; exit 2; }
henge=$(cd "$1" && pwd)
out=$here/out
mkdir -p "$out/downloads"

file=$out/downloads/phoc-0.59.0.tar.xz
[[ -s $file ]] || curl -fsSL --retry 5 --retry-all-errors --proto '=https' \
    https://sources.phosh.mobi/releases/phoc/phoc-0.59.0.tar.xz -o "$file"
echo "ae64eada4ff6b81fe1558d8c7626a3b182fefb0ee87235f97945ba2fec96e5b6  $file" | shasum -a 256 -c -

commit=$(git -C "$henge" rev-parse HEAD)
git -C "$henge" diff --quiet HEAD -- tools/arch || commit+=" with local changes"

docker build --platform linux/arm64 -t rove-phosh-build "$here"
docker run --rm --platform linux/arm64 --name "rove-phosh-build-$$" --network none \
    -e JOBS="${JOBS:-5}" -e HENGE_COMMIT="$commit" \
    -v "$here:/src:ro" -v "$henge/tools/arch:/henge/tools/arch:ro" -v "$henge/LICENSE:/henge/LICENSE:ro" \
    -v "$out/downloads:/downloads:ro" -v "$out:/out" \
    rove-phosh-build bash /src/compile.sh
(cd "$out" && shasum -a 256 rove-phoc.tar.zst)
