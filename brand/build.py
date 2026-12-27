#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools", "uharfbuzz", "pillow"]
# ///
"""Builds the logo, icon, wallpapers, header and desktop themes from tokens.json.

Run `./build.py` from anywhere. Needs uv and rsvg-convert (librsvg).
"""
import json
import re
import shutil
import subprocess
from pathlib import Path

import uharfbuzz as hb
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
from PIL import Image

ROOT = Path(__file__).resolve().parent
T = json.loads((ROOT / "tokens.json").read_text())
DARK, LIGHT, ART = (T["color"][k] for k in ("dark", "light", "art"))
CAP = 0.7  # the height of Figtree's capitals, in em
WEIGHT, SIZE, RADIUS, SPACE = T["type"]["weight"], T["type"]["size"], T["radius"], T["space"]


def write(path, text):
    path = ROOT / path
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    return path


def svg(w, h, body, title=None):
    label = f' role="img" aria-label="{title}"' if title else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}"{label}>\n{body}\n</svg>\n'


def png(source, width, target=None, opaque=False):
    target = target or source.with_suffix(".png")
    subprocess.run(["rsvg-convert", "-w", str(width), str(source), "-o", str(target)], check=True)
    if opaque:
        Image.open(target).convert("RGB").save(target, optimize=True)


def num(v):
    return f"{v:.2f}".rstrip("0").rstrip(".")


def text(s, size, x, y, weight, fill, tracking=T["type"]["tracking"]["display"]):
    """Returns `s` as one outlined path, and the x position where it ends."""
    file = str(ROOT / "fonts/Figtree[wght].ttf")
    shaper = hb.Font(hb.Face(hb.Blob.from_file_path(file)))
    shaper.set_variations({"wght": weight})
    buf = hb.Buffer()
    buf.add_str(s)
    buf.guess_segment_properties()
    hb.shape(shaper, buf, {"kern": True})
    font = TTFont(file)
    glyphs, order = font.getGlyphSet(location={"wght": weight}), font.getGlyphOrder()
    k = size / font["head"].unitsPerEm
    d = ""
    for info, pos in zip(buf.glyph_infos, buf.glyph_positions):
        pen = SVGPathPen(glyphs, ntos=num)
        glyphs[order[info.codepoint]].draw(TransformPen(pen, (k, 0, 0, -k, x, y)))
        d += pen.getCommands()
        x += pos.x_advance * k + tracking * size
    return f'<path fill="{fill}" d="{d}"/>', x - tracking * size


# The mark: a heavy R whose stem stands apart under the top bar, like a terminal's cursor. Drawn in a 206 x 240 box.
MARK_W, MARK_H = 206, 240
STEM = "M0 68H54V240H0Z"
BODY = "M0 0H122A79 79 0 0 1 144 154.9L206 240H142L80 156V104H122A25 25 0 0 0 122 54H0Z"


def mark(fill, x=0, y=0, height=MARK_H):
    return f'<path fill="{fill}" transform="translate({num(x)} {num(y)}) scale({height / MARK_H:.5f})" d="{STEM}{BODY}"/>'


def wordmark(ink, x, y, height):
    """The mark is the R of the name. `height` is its height, and `y` the baseline."""
    size = height / CAP
    word, end = text("ove", size, x + (MARK_W + 3) * height / MARK_H, y, WEIGHT["display"], ink)
    return mark(ink, x, y - height, height) + "\n" + word, end


def gradient(name, *stops, along='x2="0" y2="1"'):
    body = "".join(f'<stop offset="{at}" stop-color="{color}"/>' for at, color in stops)
    return f'<linearGradient id="{name}" {along}>{body}</linearGradient>'


def logos():
    for name, ink in (("dark", DARK["text"]), ("light", LIGHT["text"])):
        write(f"logo/mark-{name}.svg", svg(512, 512, mark(ink, (512 - 352 * MARK_W / MARK_H) / 2, 80, 352), "Rove"))
        word, end = wordmark(ink, 16, 176, 160)
        write(f"logo/wordmark-{name}.svg", svg(round(end + 16), 192, word, "Rove"))
    high = 500
    icon = f'<rect width="1024" height="1024" fill="{ART["ink"]}"/>' + mark(
        "#FFFFFF", (1024 - high * MARK_W / MARK_H) / 2, (1024 - high) / 2, high
    )
    png(write("logo/app-icon.svg", svg(1024, 1024, icon, "Rove")), 1024, opaque=True)


def wallpapers():
    for name, ground, stops in (
        ("dark", DARK["base"], ((0, ART["blue"]), (0.55, ART["night"]), (1, ART["ink"]))),
        ("light", LIGHT["surface"], ((0, ART["blue"]), (0.6, ART["sky"]), (1, ART["ice"]))),
    ):
        for shape, w, h, x, y, high in (
            ("landscape", 2752, 2064, 760, -260, 2900),
            ("portrait", 2064, 2752, 180, 300, 2900),
        ):
            body = (
                f'<defs>{gradient("g", *stops)}</defs><rect width="{w}" height="{h}" fill="{ground}"/>'
                + mark("url(#g)", x, y, high)
            )
            png(write(f"wallpapers/rove-{name}-{shape}.svg", svg(w, h, body)), w, opaque=True)


def header():
    w, h, pad = 1280, 560, 72
    lines = "".join(
        text(s, SIZE["hero"], pad - 5, 212 + i * 92, WEIGHT["display"], "#FFFFFF")[0]
        for i, s in enumerate(("Leave the", "laptop", "at home"))
    )
    sub = text("Real Linux, running locally on your iPad.", 26, pad, 482, WEIGHT["label"], "#FFFFFF", 0)[0]
    body = (
        f'<defs>{gradient("g", (0, ART["blue"]), (0.55, ART["night"]), (1, ART["ink"]))}</defs>'
        f'<clipPath id="page"><rect width="{w}" height="{h}" rx="{RADIUS["sheet"]}"/></clipPath>'
        f'<g clip-path="url(#page)"><rect width="{w}" height="{h}" fill="url(#g)"/>'
        f'{mark("#FFFFFF", 712, 84, 640)}{lines}<g opacity=".72">{sub}</g></g>'
    )
    png(write("src/header.svg", svg(w, h, body)), w * 2, ROOT / "header.png")


def fill(template, values):
    """Replaces every @{name}; an unknown name is an error."""
    return re.sub(r"@\{(\w+)\}", lambda m: str(values[m[1]]), (ROOT / "src" / template).read_text())


GLYPHS = {
    "close": '<path d="M13 13l10 10M23 13l-10 10"/>',
    "iconify": '<path d="M12 22h12"/>',
    "max": '<rect x="12" y="12" width="12" height="12" rx="3"/>',
    "max_toggled": '<rect x="11" y="14" width="11" height="11" rx="3"/><path d="M15 11h7a3 3 0 0 1 3 3v7"/>',
    "menu": '<path d="M12 14h12M12 18h12M12 22h12"/>',
    "shade": '<path d="M12 12h12M13 21l5-5 5 5"/>',
    "shade_toggled": '<path d="M12 12h12M13 17l5 5 5-5"/>',
    "desk": '<circle cx="18" cy="18" r="5"/>',
    "desk_toggled": '<circle cx="18" cy="18" r="5" fill="currentColor"/>',
}


def titlebar_buttons(folder, c):
    for old in (ROOT / folder).glob("*.svg"):
        old.unlink()
    for name, glyph in GLYPHS.items():
        for state, color in (("active", c["text"]), ("inactive", c["muted"])):
            for hover in ("", "_hover"):
                disc = ""
                if hover:
                    fill_color, color = (c["danger"], c["onDanger"]) if name == "close" else (c["pressed"], c["text"])
                    disc = f'<circle cx="18" cy="18" r="16" fill="{fill_color}"/>'
                strokes = f'<g fill="none" stroke="{color}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">'
                body = disc + strokes + glyph.replace("currentColor", color) + "</g>"
                write(f"{folder}/{name}{hover}-{state}.svg", svg(36, 36, body))


def themes():
    for name, mode, base3, base4 in (
        ("Rove", "dark", "gtk-contained-dark", "Default-dark"),
        ("Rove-light", "light", "gtk-contained", "Default-light"),
    ):
        c, touch = T["color"][mode], T["touch"]
        values = {
            **c,
            **{f"r_{k}": v for k, v in RADIUS.items()},
            **touch,
            **{f"motion_{k}": v for k, v in T["motion"].items()},
            "name": name,
            "base3": base3,
            "base4": base4,
            "titlebar_pad": (touch["titlebar"] - touch["button"]) // 2,
            "mono": T["type"]["mono"],
            "label": WEIGHT["label"],
            "title": WEIGHT["title"],
            "palette": ";".join(T["color"]["terminal"][mode]),
            "shadow": "#00000080" if mode == "dark" else "#00000033",
        }
        out = f"themes/{name}"
        shutil.rmtree(ROOT / out, ignore_errors=True)
        write(f"{out}/index.theme", fill("index.theme.in", values))
        write(f"{out}/gtk-3.0/gtk.css", fill("gtk3.css.in", values))
        write(f"{out}/gtk-4.0/gtk.css", fill("gtk4.css.in", values))
        write(f"{out}/labwc/themerc", fill("themerc.in", values))
        titlebar_buttons(f"{out}/labwc", c)
        write(f"xfce4-terminal/colorschemes/{name}.theme", fill("terminal.theme.in", values))


logos()
wallpapers()
header()
themes()
