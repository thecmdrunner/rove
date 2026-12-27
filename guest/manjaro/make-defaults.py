#!/usr/bin/env python3
"""Turn the settings Manjaro ships for new users into system defaults for Rove's XFCE session.

make-defaults.py SKEL OUT     SKEL is /etc/skel from manjaro-xfce-settings, OUT is the theme layer.

Manjaro copies /etc/skel into a new user's home. Here the user already exists, so the same settings go into a
folder in XDG_CONFIG_DIRS instead. Every value comes from Manjaro's files, except the ones set in `changes` below.
"""
import re
import shutil
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

skel, out = Path(sys.argv[1]) / ".config", Path(sys.argv[2])
xfconf = "xfce4/xfconf/xfce-perchannel-xml"
applications = Path("/usr/share/applications")


def channel(name):
    text = (skel / xfconf / f"{name}.xml").read_text()
    if name == "xfce4-desktop":
        # Manjaro's file has an unclosed tag here, so XFCE rejects it and shows its own wallpaper.
        text = re.sub(r'(name="tooltip-size"[^>]*[^/])>', r"\1/>", text)
    return ET.fromstring(text)


def put(root, path, kind, value):
    """Set one property, or a whole array when value is a list."""
    node = root
    for name in path.split("/"):
        parent, node = node, node.find(f"property[@name='{name}']")
        if node is None:
            node = ET.SubElement(parent, "property", name=name, type="empty")
    node.set("type", kind)
    if isinstance(value, list):
        for item in node.findall("value"):
            node.remove(item)
        for item in value:
            ET.SubElement(node, "value", type="int", value=str(item))
    else:
        node.set("value", str(value).lower() if isinstance(value, bool) else str(value))


def get(root, path):
    return root.find("/".join(f"property[@name='{p}']" for p in path.split("/"))).get("value")


def terminal():
    """xfce4-terminal keeps its settings in xfconf now: MiscTabPosition became misc-tab-position."""
    root = ET.Element("channel", name="xfce4-terminal", version="1.0")
    for line in (skel / "xfce4/terminal/terminalrc").read_text().splitlines():
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        key = re.sub(r"(?<=[a-z])(?=[A-Z])", "-", key).lower()
        if value in ("TRUE", "FALSE"):
            put(root, key, "bool", value == "TRUE")
        elif value.isdigit():
            put(root, key, "uint", value)
        elif re.fullmatch(r"\d+\.\d+", value):
            put(root, key, "double", value)
        else:
            put(root, key, "string", value)
    return root


layer = {name: channel(name) for name in
         ("xsettings", "xfce4-panel", "xfce4-desktop", "xfce4-notifyd", "xfce4-settings-manager", "thunar")}
layer["xfce4-terminal"] = terminal()
wallpaper = get(layer["xfce4-desktop"], "backdrop/screen0/monitor0/last-image")
style = get(layer["xfce4-desktop"], "backdrop/screen0/monitor0/image-style")
workspace = "backdrop/screen0/monitorHEADLESS-1/workspace0"
stock_palette = ("#000000;#aa0000;#00aa00;#aa5500;#0000aa;#aa00aa;#00aaaa;#aaaaaa;"
                 "#555555;#ff5555;#55ff55;#ffff55;#5555ff;#ff55ff;#55ffff;#ffffff")

changes = {
    "xsettings": [
        # Manjaro uses Papirus-Maia and its own copy of Breeze's cursor. Rove uses the originals.
        ("Net/IconThemeName", "string", "Papirus"),
        ("Gtk/CursorThemeName", "string", "breeze_cursors"),
        # Zero means "ask X11". Wayland needs a number.
        ("Gtk/CursorThemeSize", "int", 24),
        # Manjaro leaves this one at XFCE's default. Rove's own layer below sets another font.
        ("Gtk/MonospaceFontName", "string", "Monospace 10"),
    ],
    "xfce4-panel": [
        ("panels/panel-0/size", "uint", 40),  # 36 on Manjaro
        ("panels/dark-mode", "bool", False),  # set by Rove's layer
        # Clipman puts its icon in the tray on Manjaro. Under Wayland it only works as a panel plugin.
        ("panels/panel-0/plugin-ids", "array", [8, 3, 7, 1, 4, 10, 6, 9, 5, 2]),
        ("plugins/plugin-10", "string", "xfce4-clipman-plugin"),
    ],
    "xfce4-desktop": [
        # Manjaro's file still uses names from before XFCE 4.12.
        (f"{workspace}/last-image", "string", wallpaper),
        (f"{workspace}/image-style", "int", style),
        ("desktop-icons/file-icons/show-filesystem", "bool", True),
    ],
    "xfce4-terminal": [
        # The login shell stays bash, because ~/.bash_profile starts the desktop.
        ("run-custom-command", "bool", True),
        ("custom-command", "string", "/usr/bin/zsh"),
        # XFCE's own values, to undo the ones in Rove's layer.
        ("font-name", "string", "Monospace 12"),
        ("color-foreground", "string", "#ffffff"),
        ("color-background", "string", "#000000"),
        ("color-cursor-use-default", "bool", True),
        ("color-selection-use-default", "bool", True),
        ("tab-activity-color", "string", "#aa0000"),
        ("color-palette", "string", stock_palette),
    ],
}

shutil.rmtree(out, ignore_errors=True)
(out / xfconf).mkdir(parents=True)
for name, root in layer.items():
    for change in changes.get(name, []):
        put(root, *change)
    ET.indent(root)
    ET.ElementTree(root).write(out / xfconf / f"{name}.xml", encoding="UTF-8", xml_declaration=True)

favorites = {
    "exo-mail-reader.desktop": "thunderbird",  # only when a mail program is installed
    "org.manjaro.pamac-manager.desktop": "org.manjaro.pamac.manager",  # Manjaro's file has the old name
}
menu = []
for line in (skel / "xfce4/panel/whiskermenu-8.rc").read_text().splitlines():
    if line.startswith("favorites="):
        ids = []
        for item in line.removeprefix("favorites=").split(","):
            needs = favorites.get(item)
            if needs is None:
                ids.append(item)
            elif list(applications.glob(f"*{needs}.desktop")):
                ids.append(item if "mail" in item else f"{needs}.desktop")
        line = "favorites=" + ",".join(ids)
    elif line.startswith(("show-command-lockscreen=", "show-command-switchuser=")):
        # XFCE's lock screen and user switching need X11 and a login screen.
        line = line.split("=")[0] + "=false"
    menu.append(line)
(out / "xfce4/whiskermenu").mkdir()
(out / "xfce4/whiskermenu/defaults.rc").write_text("\n".join(menu) + "\n")

for name in ("Kvantum/kvantum.kvconfig", "Thunar/uca.xml", "xfce4/helpers.rc", "qt5ct/qt5ct.conf"):
    target = out / name
    target.parent.mkdir(parents=True, exist_ok=True)
    # Manjaro asks Kvantum for "Matcha", but the theme in its package is called Matchama.
    target.write_text(re.sub(r"(?m)^theme=Matcha$", "theme=Matchama", (skel / name).read_text()))

# Manjaro asks Qt 5 for Cantarell, which its edition does not install, and has no settings for Qt 6, so those apps
# would look plain. Use the desktop's fonts, and give Qt 6 the same settings.
qt = (out / "qt5ct/qt5ct.conf").read_text()
for number, version in ((5, "50"), (6, "400")):
    fonts = (f'[Fonts]\nfixed="Monospace,10,-1,5,{version},0,0,0,0,0"\n'
             f'general="Noto Sans,10,-1,5,{version},0,0,0,0,0"\n\n')
    target = out / f"qt{number}ct/qt{number}ct.conf"
    target.parent.mkdir(exist_ok=True)
    target.write_text(re.sub(r"\[Fonts\]\n[^\[]*", lambda _: fonts, qt.replace("Papirus-Maia", "Papirus")))
