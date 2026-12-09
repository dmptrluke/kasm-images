#!/usr/bin/env bash
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
# Pin theme sources by Git object rather than tracking an unreviewed branch.
git init -q "$tmp/qogir"
git -C "$tmp/qogir" fetch -q --depth=1 https://github.com/vinceliuice/Qogir-theme.git e7b3146860e5e981a075b4b56facf8e1c2ae5abb
git -C "$tmp/qogir" checkout -q --detach FETCH_HEAD
bash "$tmp/qogir/install.sh" -d /usr/share/themes -t default -c dark
test -s /usr/share/themes/Qogir-Dark/gtk-3.0/gtk.css
test -s /usr/share/themes/Qogir-Dark/xfwm4/themerc
curl -fsSL --retry 3 https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-folders/0f838ee5679229e3a3e97e3b333c222c9e9615b4/papirus-folders -o "$tmp/papirus-folders"
bash "$tmp/papirus-folders" -t Papirus -C blue -o
# Source: iTerm2-Color-Schemes, pinned revision; XFCE-native presets.
dir=/usr/share/xfce4/terminal/colorschemes
install -d "$dir"
for theme in 'GitHub Dark High Contrast' 'TokyoNight Storm' 'Dracula' 'Tomorrow Night Bright' 'Catppuccin Mocha' 'Atom One Dark' 'Builtin Tango Dark' 'Gruvbox Dark'; do
    encoded="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "$theme")"
    curl -fsSL --retry 3 "https://raw.githubusercontent.com/mbadolato/iTerm2-Color-Schemes/a2b2c40458fd59fa15bb42a7c366cfb0b1d0fb81/xfce4terminal/$encoded.theme" -o "$dir/$theme.theme"
done
# Keep the upstream VS Code installation; do not impose --no-sandbox.
for f in /usr/share/applications/code.desktop /usr/share/applications/code-url-handler.desktop /usr/share/applications/com.microsoft.VSCode.desktop "$HOME/Desktop/code.desktop"; do
    if [ -f "$f" ]; then sed -i '/^Exec=/s/ --no-sandbox\b//g' "$f"; fi
done
