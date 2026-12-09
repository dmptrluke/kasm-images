#!/usr/bin/env bash
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl -fsSL --retry 3 https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/NerdFontsSymbolsOnly.zip -o symbols.zip
echo 'fdca3682534f6f65e1ccb2345b0362ccf67d9b8eca7c8025330946e93e2473bc  symbols.zip' | sha256sum -c -
unzip -oq symbols.zip
install -D -m 0644 SymbolsNerdFontMono-Regular.ttf /usr/share/fonts/truetype/nerd-fonts/SymbolsNerdFontMono-Regular.ttf
install -d /etc/fonts/conf.d
cat > /etc/fonts/conf.d/99-kasm-monospace.conf <<'EOF'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <alias binding="strong">
    <family>monospace</family>
    <prefer><family>Noto Sans Mono</family></prefer>
    <accept><family>Symbols Nerd Font Mono</family><family>Noto Sans Symbols 2</family><family>Noto Color Emoji</family></accept>
  </alias>
  <alias>
    <family>Noto Sans Mono</family>
    <accept><family>Symbols Nerd Font Mono</family><family>Noto Sans Symbols 2</family><family>Noto Color Emoji</family></accept>
  </alias>
  <alias>
    <family>JetBrains Mono</family>
    <accept><family>Symbols Nerd Font Mono</family><family>Noto Sans Symbols 2</family><family>Noto Color Emoji</family></accept>
  </alias>
</fontconfig>
EOF
fc-cache -f
