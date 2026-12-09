#!/usr/bin/env bash
set -euo pipefail
# Update the version and both digests together from the upstream release.
version=v3.5.1
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl --fail --silent --show-error --location --retry 3 \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/$version/0xProto.zip" -o 0xProto.zip
curl --fail --silent --show-error --location --retry 3 \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/$version/RobotoMono.zip" -o RobotoMono.zip
sha256sum --check <<'CHECKSUMS'
8951412356611266734e2e9904173d437b804af1ffce4fe1804feef4fe9c8c3b  0xProto.zip
b5db570b0b2bf5a3a62911aeefd2c8df91a12dcb66261169e7353f984002d5b7  RobotoMono.zip
CHECKSUMS
for font in 0xProto RobotoMono; do
    install -d "/usr/share/fonts/truetype/nerd-fonts/$font"
    unzip -oq "$font.zip" '*.ttf' -d "/usr/share/fonts/truetype/nerd-fonts/$font"
done
fc-cache -f
