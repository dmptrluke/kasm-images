#!/usr/bin/env bash
set -euo pipefail
test "$(id -u)" = 1000
test -x /dockerstartup/set_user_permission.sh
test "$(getent passwd kasm-user | cut -d: -f7)" = /bin/zsh
test "$SHELL" = /bin/zsh
test -s /home/kasm-default-profile/.zshrc
for tool in zsh zoxide fzf batcat jq git python3 xarchiver tmux btop uv uvx ruff gh rsync mtr code vivaldi-stable xfce4-popup-whiskermenu; do
    command -v "$tool"
done
python3 -c 'import venv'
uv --version
ruff --version
gh --version
code --version
vivaldi-stable --version
! command -v subl
test -s /usr/share/themes/Qogir-Dark/gtk-3.0/gtk.css
test -s /usr/share/themes/Qogir-Dark/xfwm4/themerc
test -s /usr/share/icons/Papirus-Dark/index.theme
test -s /usr/share/icons/breeze_cursors/index.theme
fonts="$(fc-list : family)"
for font in 'Noto Sans Mono' 'JetBrains Mono' 'Symbols Nerd Font Mono' 'Inter'; do
    grep -Fqi "$font" <<< "$fonts"
done
fc-match -f '%{family}\n' monospace | grep -Fq 'Noto Sans Mono'
fc-match -f '%{family}\n' 'monospace:charset=f120' | grep -Fq 'Symbols Nerd Font Mono'
case "$(dpkg --print-architecture)" in
    amd64) dpkg-query -W -f='${Status}\n' 1password | grep -qx 'install ok installed' ;;
    arm64) ;;
    *) exit 1 ;;
esac
python3 - <<'PY'
import configparser
from pathlib import Path
import xml.etree.ElementTree as ET
root = Path("/home/kasm-default-profile/.config")
for name in ["GitHub Dark High Contrast", "TokyoNight Storm", "Dracula", "Tomorrow Night Bright", "Catppuccin Mocha", "Atom One Dark", "Builtin Tango Dark", "Gruvbox Dark"]:
    p = configparser.ConfigParser(interpolation=None)
    p.read(Path("/usr/share/xfce4/terminal/colorschemes") / (name + ".theme"))
    assert len(p["Scheme"]["ColorPalette"].split(";")) == 16, name
panel = ET.parse(root / "xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml")
assert any(p.get("value") == "whiskermenu" for p in panel.iter("property"))
assert any(p.get("value") == "tasklist" for p in panel.iter("property"))
assert (root / "kasm-custom/desktop-v1").exists()
assert (root / "kasm-custom/desktop-v2").exists()
plugins = panel.find("property[@name='plugins']")
menus = [p for p in plugins.findall("property") if p.get("value") == "whiskermenu"]
assert menus
for menu in menus:
    assert menu.find("property[@name='menu-width']").get("value") == "600"
    assert menu.find("property[@name='position-categories-alternate']").get("value") == "true"
terminal = ET.parse(root / "xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml")
assert terminal.find("property[@name='font-name']").get("value") == "Noto Sans Mono 11"
assert terminal.find("property[@name='font-use-system']").get("value") == "false"
PY
