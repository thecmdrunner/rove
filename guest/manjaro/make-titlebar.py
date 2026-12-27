#!/usr/bin/env python3
"""Write labwc themes in the style of Matcha's xfwm4 themes, with buttons drawn after their shapes.

make-titlebar.py THEMERC OUT     THEMERC has $names for colours. OUT is the themes folder.
"""
import sys
from pathlib import Path
from string import Template

template, themes = Template(Path(sys.argv[1]).read_text()), Path(sys.argv[2])

# Read off the images and themerc of the xfwm4 themes in matcha-gtk-theme.
colours = {
    "Rove-Matcha-sea": dict(  # what Manjaro uses: a dark bar on light windows
        bar="#1b2224", border="#1b2224", line="#313839", text="#afb8c5", icon="#8a8e93", dim="#5a6164",
        hover="#3a4a4d", bright="#c4c7cc", close="#cc575d", menu="#d3d8e2"),
    "Rove-Matcha-dark-sea": dict(
        bar="#141a1b", border="#2b3031", line="#2b3031", text="#afb8c5", icon="#888c90", dim="#565d5e",
        hover="#364548", bright="#c4c7cc", close="#cc575d", menu="#d3d8e2"),
    "Rove-Matcha-light-sea": dict(
        bar="#f2f2f2", border="#c2c2c2", line="#c2c2c2", text="#303d41", icon="#606867", dim="#b1b4b4",
        hover="#c4c4c4", bright="#505958", close="#f46067", menu="#303d41"),
}
shapes = {
    "iconify": "M13.5 16.5h9v3h-9z",
    "max": "M16 13h5.5a1.5 1.5 0 0 1 1.5 1.5V20zM13 16l7 7h-5.5a1.5 1.5 0 0 1-1.5-1.5z",
    "max_toggled": "M18.5 11.5v6h6zM17.5 24.5v-6h-6z",
    "shade": "M18 11.5l6.5 7h-13zM11.5 20.5h13v3h-13z",
    "shade_toggled": "M18 24.5l6.5-7h-13zM11.5 12.5h13v3h-13z",
    "menu": "M12 13h12v2H12zM12 17h12v2H12zM12 21h12v2H12z",
}


def circle(radius, colour):
    return f'<circle cx="18" cy="18" r="{radius}" fill="{colour}"/>'


for theme, c in colours.items():
    out = themes / theme / "labwc"
    out.mkdir(parents=True, exist_ok=True)
    (out / "themerc").write_text(template.substitute(c))
    buttons = {}
    for name, path in shapes.items():
        buttons[f"{name}-active"] = f'<path d="{path}" fill="{c["icon"]}"/>'
        buttons[f"{name}-inactive"] = f'<path d="{path}" fill="{c["dim"]}"/>'
        for state in ("active", "inactive"):
            buttons[f"{name}_hover-{state}"] = circle(13, c["hover"]) + f'<path d="{path}" fill="{c["bright"]}"/>'
    cross = f'<path d="M14.5 14.5l7 7M21.5 14.5l-7 7" stroke="{c["bar"]}" stroke-width="2.6"/>'
    buttons["close-active"] = circle(9, c["close"]) + cross
    buttons["close-inactive"] = circle(9, c["dim"]) + cross
    for state in ("active", "inactive"):
        buttons[f"close_hover-{state}"] = circle(13, "#f46067") + cross
    for name, body in buttons.items():
        (out / f"{name}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36">{body}</svg>\n')
