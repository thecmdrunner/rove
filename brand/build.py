#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["fonttools", "uharfbuzz", "pillow"]
# ///
"""Builds the logo, icon, wallpapers, header and desktop themes from tokens.json.

Run `./build.py` from anywhere. Needs uv and rsvg-convert (librsvg).
"""
import json
import math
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
    file = str(ROOT / "fonts/SchibstedGrotesk[wght].ttf")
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


# The mark: a shell tilde (home) that is also a wave, with the sun above it.
# All numbers are for a 456 x 361 box.
R, W, TAIL = 88, 104, 36
MARK_W, MARK_H, MID = 4 * R + W, 361, 221


def mark(wave, sun, x=0, y=0, scale=1.0):
    o, i, c = R + W / 2, R - W / 2, W / 2
    d = (
        f"M0 {MID}a{o} {o} 0 0 1 {2 * o} 0a{i} {i} 0 0 0 {2 * i} 0v-{TAIL}a{c} {c} 0 0 1 {W} 0v{TAIL}"
        f"a{o} {o} 0 0 1 -{2 * o} 0a{i} {i} 0 0 0 -{2 * i} 0v{TAIL}a{c} {c} 0 0 1 -{W} 0z"
    )
    d = re.sub(r"(\d)\.0\b", r"\1", d)
    return (
        f'<g transform="translate({num(x)} {num(y)}) scale({num(scale * 1000)}e-3)">'
        f'<path fill="{wave}" d="{d}"/><circle fill="{sun}" cx="{W // 2 + 3 * R}" cy="66" r="66"/></g>'
    )


def lockup(ink, x, y, height):
    """Mark and wordmark side by side. `height` is the cap height of the word."""
    size = height / 0.7
    scale = height * 1.12 / MARK_H
    body = mark(ink, ART["sun"], x, y - MARK_H * scale, scale)
    word, end = text("Rove", size, x + MARK_W * scale + height * 0.36, y, WEIGHT["display"], ink)
    return body + "\n" + word, end


def logos():
    for name, ink in (("dark", DARK["text"]), ("light", LIGHT["text"])):
        write(f"logo/mark-{name}.svg", svg(512, 512, mark(ink, ART["sun"], 28, 80), "Rove"))
        word, end = text("Rove", 200, 8, 168, WEIGHT["display"], ink)
        write(f"logo/wordmark-{name}.svg", svg(round(end + 8), 192, word, "Rove"))
        both, end = lockup(ink, 24, 184, 140)
        write(f"logo/lockup-{name}.svg", svg(round(end + 24), 208, both, "Rove"))
    s = 1.5
    icon = (
        f'<defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="{ART["shallows"]}"/>'
        f'<stop offset=".45" stop-color="{ART["lagoon"]}"/><stop offset="1" stop-color="{ART["tide"]}"/></linearGradient></defs>'
        f'<rect width="1024" height="1024" fill="url(#g)"/>'
        + mark(DARK["base"], ART["sun"], (1024 - MARK_W * s) / 2, (1024 - MARK_H * s) / 2, s)
    )
    png(write("logo/app-icon.svg", svg(1024, 1024, icon, "Rove")), 1024, opaque=True)


def tide(cx, cy, r, colors, slope=52, half_waves=3):
    """The mark's wave as nested tide lines, with the sun sitting in the trough right of (cx, cy)."""
    sin, cos = math.sin(math.radians(slope)), math.cos(math.radians(slope))
    step = 2 * r * sin
    x = -half_waves * step
    d = f"M{num(x)} 0" + "".join(
        f"a{r} {r} 0 0 {(i + half_waves) % 2} {num(step)} 0" for i in range(2 * half_waves)
    )
    band = 2 * r / len(colors)
    lines = "".join(
        f'<path d="{d}" stroke="{c}" stroke-width="{num(2 * r - i * band)}"/>' for i, c in enumerate(colors)
    )
    sun = f'<circle cx="{num(step / 2)}" cy="{num(-r * (cos + 0.42))}" r="{num(r * 0.58)}" fill="{ART["sun"]}"/>'
    return f'<g transform="translate({cx} {cy})" fill="none">{lines}{sun}</g>'


WAVES = {
    "dark": (DARK["base"], [ART[k] for k in ("abyss", "deep", "tide", "lagoon", "shallows")]),
    "light": (LIGHT["surface"], [ART[k] for k in ("foam", "shallows", "lagoon", "tide", "deep")]),
}


def wallpapers():
    for name, (ground, colors) in WAVES.items():
        for shape, w, h, cx, cy, r in (
            ("landscape", 2752, 2064, 1500, 1420, 560),
            ("portrait", 2064, 2752, 1000, 1960, 520),
        ):
            body = f'<rect width="{w}" height="{h}" fill="{ground}"/>' + tide(cx, cy, r, colors)
            png(write(f"wallpapers/rove-{name}-{shape}.svg", svg(w, h, body)), w, opaque=True)


def header():
    w, h = 1280, 520
    ink, pad = DARK["text"], SPACE[7]
    logo, _ = lockup(ink, pad, pad + 40, 40)
    lines = "".join(
        text(s, SIZE["hero"], pad - 4, 270 + i * SIZE["hero"], WEIGHT["display"], ink)[0]
        for i, s in enumerate(("Leave the", "laptop at home"))
    )
    sub = text("Real Linux, running locally on your iPad.", 24, pad, 416, WEIGHT["body"], DARK["muted"], 0)[0]
    k = 0.26
    body = (
        f'<clipPath id="page"><rect width="{w}" height="{h}" rx="{RADIUS["sheet"]}"/></clipPath>'
        f'<clipPath id="screen"><rect width="2752" height="2064" rx="{RADIUS["card"] / k:.0f}"/></clipPath>'
        f'<g clip-path="url(#page)"><rect width="{w}" height="{h}" fill="{DARK["base"]}"/>'
        f'<rect x="684" y="68" width="739" height="560" rx="{RADIUS["sheet"]}" fill="{DARK["pressed"]}"/>'
        f'<g transform="translate(696 80) scale({k})" clip-path="url(#screen)">'
        f'<rect width="2752" height="2064" fill="{DARK["base"]}"/>{tide(1120, 1180, 500, WAVES["dark"][1])}</g>'
        f"{logo}{lines}{sub}</g>"
    )
    source = write("src/header.svg", svg(w, h, body))
    png(source, w * 2, ROOT / "header.png")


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
            "shadow": "#00000080" if mode == "dark" else "#0B121433",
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
