# An Arch Linux ARM build environment made only of signed packages.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS bootstrap
RUN apt-get -qq update && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y --no-install-recommends \
    ca-certificates curl gnupg libarchive-tools pacman-package-manager xz-utils
COPY pacman.conf /etc/rove-pacman.conf
RUN set -eu; \
    get() { curl -fsSL --retry 6 --retry-all-errors --proto '=https' --proto-redir '=https' "$1" -o "$2"; }; \
    mirror=https://arm-stable-mirror.omarchy.org/aarch64; \
    keyring=archlinuxarm-keyring-20240419-2-any.pkg.tar.xz; \
    get "$mirror/core/$keyring" "/tmp/$keyring"; \
    echo "3cb36869edfe413672a6e932cc55d7f8386e1a9d3b38663cfb3bc6fe0d146e21  /tmp/$keyring" | sha256sum -c -; \
    mkdir -m 700 /keys; \
    bsdtar -xOf "/tmp/$keyring" usr/share/pacman/keyrings/archlinuxarm.gpg | gpg --batch --homedir /keys --import; \
    echo '68B3537F39A313B3E574D06777193F152BDBE6A6:6:' | gpg --homedir /keys --import-ownertrust; \
    mkdir -p /arch/var/lib/pacman/sync /arch/var/cache/pacman/pkg; \
    for repo in core extra; do get "$mirror/$repo/$repo.db" "/arch/var/lib/pacman/sync/$repo.db"; done; \
    for try in 1 2 3 4 5; do \
        pacman --config /etc/rove-pacman.conf --root /arch --gpgdir /keys --cachedir /pkg --noscriptlet --noconfirm \
            -S --needed bash coreutils findutils grep sed tar zstd xz patch binutils gcc meson ninja pkgconf python \
            gettext glib2-devel glslang vulkan-headers wayland-protocols phoc && break; \
        test "$try" != 5; sleep 5; \
    done; \
    chroot /arch ldconfig

FROM scratch
COPY --from=bootstrap /arch /
