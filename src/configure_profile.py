#!/usr/bin/env python3
"""One-time, narrowly scoped desktop migration, before XFCE starts."""
import configparser
import json
import os
from pathlib import Path
import sys
import tempfile
import xml.etree.ElementTree as ET

VERSION = "desktop-v1"
SCHEME = Path("/usr/share/xfce4/terminal/colorschemes/GitHub Dark High Contrast.theme")

def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    # Replace the file atomically, without following an existing file symlink.
    fd, tmp = tempfile.mkstemp(dir=path.parent)
    try:
        with os.fdopen(fd, "w") as f:
            f.write(text)
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)

def xml_config(path, channel):
    if path.exists():
        return ET.parse(path).getroot()
    return ET.Element("channel", name=channel, version="1.0")

def prop(node, name, kind, value=None):
    item = next((p for p in node.findall("property") if p.get("name") == name), None)
    if item is None:
        item = ET.SubElement(node, "property", name=name)
    item.set("type", kind)
    if value is not None:
        item.set("value", str(value))
    return item

def save_xml(path, root):
    ET.indent(root)
    write(path, '<?xml version="1.0" encoding="UTF-8"?>\n' + ET.tostring(root, encoding="unicode") + "\n")

def parser():
    p = configparser.ConfigParser(interpolation=None, strict=False)
    p.optionxform = str
    return p

def apply(home):
    marker = home / ".config/kasm-custom" / VERSION
    if marker.exists():
        return
    xml = home / ".config/xfce4/xfconf/xfce-perchannel-xml"
    path = xml / "xsettings.xml"
    root = xml_config(path, "xsettings")
    for group, values in {
        "Net": {"ThemeName": ("string", "Qogir-Dark"), "IconThemeName": ("string", "Papirus-Dark")},
        "Gtk": {"FontName": ("string", "Inter 10"), "MonospaceFontName": ("string", "Monospace 11"), "CursorThemeName": ("string", "Breeze_Snow"), "CursorThemeSize": ("int", 24)},
        "Xft": {"Antialias": ("int", 1), "Hinting": ("int", 1), "HintStyle": ("string", "hintslight"), "RGBA": ("string", "none")},
    }.items():
        parent = prop(root, group, "empty")
        for name, (kind, value) in values.items():
            prop(parent, name, kind, value)
    # KDE's normal default cursor is Breeze, not Breeze Snow.
    gtk = prop(root, "Gtk", "empty")
    prop(gtk, "CursorThemeName", "string", "breeze_cursors")
    save_xml(path, root)
    path = xml / "xfwm4.xml"
    root = xml_config(path, "xfwm4")
    general = prop(root, "general", "empty")
    prop(general, "theme", "string", "Qogir-Dark")
    prop(general, "title_font", "string", "Inter Medium 10")
    save_xml(path, root)
    path = xml / "xfce4-panel.xml"
    if path.exists():
        root = xml_config(path, "xfce4-panel")
        for plugin in root.findall(".//property"):
            if plugin.get("value") == "applicationsmenu" and plugin.get("name", "").startswith("plugin-"):
                plugin.set("value", "whiskermenu")
                for child in list(plugin):
                    plugin.remove(child)
                suffix = plugin.get("name").split("-")[-1]
                rc = home / ".config/xfce4/panel" / ("whiskermenu-" + suffix + ".rc")
                if not rc.exists():
                    write(rc, "button-icon=applications-other\nshow-button-title=false\nshow-button-icon=true\n")
        save_xml(path, root)
    path = home / ".config/xfce4/terminal/terminalrc"
    cfg = parser()
    cfg.read(path)
    if not cfg.has_section("Configuration"):
        cfg.add_section("Configuration")
    theme = parser()
    theme.read(SCHEME)
    target = cfg["Configuration"]
    for key, val in theme["Scheme"].items():
        if key.startswith("Color"):
            target[key] = val
    target.update({"FontName": "Monospace 11", "FontUseSystem": "FALSE", "BackgroundMode": "TERMINAL_BACKGROUND_SOLID", "RunCustomCommand": "FALSE"})
    from io import StringIO
    out = StringIO()
    cfg.write(out, space_around_delimiters=False)
    write(path, out.getvalue())
    path = home / ".config/Code/User/settings.json"
    try:
        settings = json.loads(path.read_text()) if path.exists() else {}
        if not isinstance(settings, dict):
            raise ValueError("not a JSON object")
    except (ValueError, OSError) as exc:
        # VS Code allows JSONC. Never destroy comments or custom settings.
        print(f"Skipping existing VS Code settings: {exc}", file=sys.stderr)
    else:
        settings.update({"editor.fontFamily": "'JetBrains Mono', monospace", "editor.fontLigatures": False, "terminal.integrated.fontFamily": "monospace", "terminal.integrated.fontSize": 15})
        write(path, json.dumps(settings, indent=2) + "\n")
    (home / "Desktop/sublime_text.desktop").unlink(missing_ok=True)
    write(marker, VERSION + "\n")

def install_hook():
    path = Path("/dockerstartup/vnc_startup.sh")
    text = path.read_text()
    anchor = "\nstart_window_manager\n"
    if text.count(anchor) != 1:
        raise RuntimeError("Kasm startup hook changed; review before building")
    # The persistent profile has already been loaded, but XFCE has not started.
    # Keep desktop available if an unusual existing profile fails migration.
    replacement = '\nexport SHELL=/bin/zsh\npython3 /usr/local/lib/kasm-custom/configure_profile.py "$HOME" || echo "Desktop migration failed" >&2\nstart_window_manager\n'
    path.write_text(text.replace(anchor, replacement))

if __name__ == "__main__":
    if sys.argv[1] == "--install-hook":
        install_hook()
    else:
        apply(Path(sys.argv[1]))
