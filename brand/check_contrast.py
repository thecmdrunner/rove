#!/usr/bin/env python3
"""Fails if any colour pair used for text or controls misses WCAG 2.2 AA."""
import json
import sys
from pathlib import Path

COLOR = json.loads((Path(__file__).resolve().parent / "tokens.json").read_text())["color"]
TEXT, CONTROL = 4.5, 3.0
PAIRS = [
    (fg, bg, TEXT)
    for fg, grounds in {
        "text": ("base", "surface", "raised", "pressed"),
        "muted": ("base", "surface", "raised"),
        "accent": ("base", "surface"),
        "danger": ("base", "surface"),
        "success": ("base", "surface"),
        "warning": ("base", "surface"),
        "onAction": ("action",),
        "onAccent": ("accent",),
        "onDanger": ("danger",),
    }.items()
    for bg in grounds
] + [
    ("base", "muted", TEXT),  # main button under the pointer
    ("outline", "base", CONTROL),
    ("outline", "surface", CONTROL),
    ("accent", "pressed", CONTROL),
    ("text", "raised", CONTROL),
]


def luminance(value):
    parts = [int(value[i : i + 2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in parts)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    low, high = sorted((luminance(a), luminance(b)))
    return (high + 0.05) / (low + 0.05)


rows = [(f"{m} {fg} on {bg}", ratio(COLOR[m][fg], COLOR[m][bg]), need) for m in ("dark", "light") for fg, bg, need in PAIRS]
for mode, palette in COLOR["terminal"].items():
    # Colour 0 is the terminal's own black, a background colour in dark mode.
    rows += [
        (f"{mode} terminal colour {i}", ratio(c, COLOR[mode]["base"]), CONTROL if i == 8 else TEXT)
        for i, c in enumerate(palette)
        if (mode, i) != ("dark", 0)
    ]
bad = 0
for name, value, need in rows:
    ok = value >= need
    bad += not ok
    print(f"{'pass' if ok else 'FAIL'}  {value:5.2f} (needs {need})  {name}")
print(f"{len(rows) - bad} of {len(rows)} pass")
sys.exit(bool(bad))
