#!/usr/bin/env python3
"""Draw the title bar buttons of the labwc theme, after the shapes in Matcha-sea's xfwm4 theme.

make-titlebar.py OUT
"""
import sys
from pathlib import Path

out = Path(sys.argv[1])
icon, dim, bar = "#8a8e93", "#5a6164", "#1b2224"
hover, bright = "#3a4a4d", "#c4c7cc"


def draw(shape, colour, back=None, cut=bar):
    ring = f'<circle cx="18" cy="18" r="13" fill="{back}"/>' if back else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36">{ring}'
            f'{shape.format(c=colour, cut=cut)}</svg>\n')


shapes = {
    "iconify": '<path d="M13.5 16.5h9v3h-9z" fill="{c}"/>',
    "max": '<path d="M16 13h5.5a1.5 1.5 0 0 1 1.5 1.5V20zM13 16l7 7h-5.5a1.5 1.5 0 0 1-1.5-1.5z" fill="{c}"/>',
    "max_toggled": '<path d="M18.5 11.5v6h6zM17.5 24.5v-6h-6z" fill="{c}"/>',
    "shade": '<path d="M18 11.5l6.5 7h-13zM11.5 20.5h13v3h-13z" fill="{c}"/>',
    "menu": '<path d="M12 13h12v2H12zM12 17h12v2H12zM12 21h12v2H12z" fill="{c}"/>',
}
shapes["shade_toggled"] = '<path d="M18 24.5l6.5-7h-13zM11.5 12.5h13v3h-13z" fill="{c}"/>'
close = '<circle cx="18" cy="18" r="{r}" fill="{b}"/><path d="M14.5 14.5l7 7M21.5 14.5l-7 7" stroke="{x}" stroke-width="2.6"/>'

for name, shape in shapes.items():
    files = {"-active": draw(shape, icon), "-inactive": draw(shape, dim)}
    for state in ("active", "inactive"):
        files[f"_hover-{state}"] = draw(shape, bright, hover)
    for suffix, svg in files.items():
        (out / f"{name}{suffix}.svg").write_text(svg)
for suffix, r, back in (("-active", 9, "#cc575d"), ("-inactive", 9, "#5a6164"),
                        ("_hover-active", 13, "#f46067"), ("_hover-inactive", 13, "#f46067")):
    body = close.format(r=r, b=back, x=bar)
    (out / f"close{suffix}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36">{body}</svg>\n')
