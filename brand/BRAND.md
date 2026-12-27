# Rove brand

Rove is real Linux running locally on an iPad, for the day you leave the laptop at home. The brand is black, white and one electric blue, with one heavy letter and very few words.

## Principles

1. **One thing per surface.** One headline, one main action, plenty of space.
2. **Black and white first.** The interface is black or white. Blue arrives in one strong place: a gradient behind the mark, or the thing that is switched on.
3. **Readable in the sun.** Text meets WCAG AA in both modes. Run `./check_contrast.py` after any colour change.
4. **Made for a finger.** Buttons are at least 36 px, menu rows 44 px, title bars 40 px.

## Mark

A heavy R. Its stem stands apart under the top bar, like the block cursor of a terminal, and it is the R of the name in the wordmark.

- `logo/mark-*.svg` and `logo/wordmark-*.svg`. Use the `dark` files on dark backgrounds and the `light` files on light ones.
- `logo/app-icon.svg` and `logo/app-icon.png` for the iPad app: the white mark on black. iPadOS rounds the corners.
- Smallest size is 20 px high for the mark and 80 px wide for the wordmark. Leave clear space equal to the width of the stem.
- It is white or black, or cut out of the blue gradient at wallpaper size. Do not tilt it, outline it or close the gap.

## Colour

All values live in `tokens.json`.

| Role | Dark | Light |
| --- | --- | --- |
| Base | `#000000` | `#FFFFFF` |
| Surface | `#131518` | `#F4F5F7` |
| Raised | `#1F2226` | `#E9EBEF` |
| Text | `#FFFFFF` | `#000000` |
| Muted text | `#A0A7B1` | `#505863` |
| Main action | `#FFFFFF` | `#000000` |
| Accent | `#6480FF` | `#2743E0` |
| Danger | `#FF7F87` | `#B9203A` |

- The main button is solid white on dark and solid black on light. Blue marks what is selected, focused or switched on.
- Artwork runs from electric blue, `#2446FF`, through night, `#0A1257`, to black. On light backgrounds it runs from the same blue to ice, `#E4EAFF`.

## Type

- **Figtree** for everything people read. Headlines are extra bold (800), tight (-4.5% tracking) and set solid.
- **Geist Mono** for the terminal and code.

Both are under the SIL Open Font License 1.1. The files and licences are in `fonts/`.

## Shape

Buttons are pills. Fields and menus use a 12 px radius, cards 20 px, windows 6 px, large sheets 28 px. Surfaces are flat: use a lighter or darker step before a shadow. Spacing follows 4, 8, 12, 16, 24, 32, 48, 64, 96.

## Motion

Short and physical. 100 ms for a press, 160 ms for a change of state, 280 ms for something that moves, all with `cubic-bezier(0.2, 0.8, 0.2, 1)`. Nothing loops, and nothing moves when reduced motion is on.

## Voice

Plain and confident. Say what it does, then stop. Sentence case everywhere, and no small uppercase labels above headings.

- Yes: "Leave the laptop at home." "Saved. Works offline."
- No: "Unleash a revolutionary computing experience."

## Desktop theme

```sh
cp -r themes/* /usr/share/themes/
cp xfce4-terminal/colorschemes/* /usr/share/xfce4/terminal/colorschemes/
```

Set the GTK theme and the labwc theme to `Rove` or `Rove-light`, and the interface font to Figtree 11. Rounded windows are a labwc setting, not a theme one, so add this to `rc.xml`:

```xml
<theme><name>Rove</name><cornerRadius>6</cornerRadius></theme>
```

GTK 3 is the main target, built on Adwaita. Plain GTK 4 apps are covered too. libadwaita apps ignore themes by design.

Wallpapers come in landscape (2752x2064) and portrait (2064x2752), dark and light.

## Inspiration, and what is ours

Revolut's design inspired the approach: a single heavy R as the mark, a black and white base, very bold and tight headlines, pill buttons beside large rounded cards, one vivid blue, and very few words.

The R is drawn from scratch for Rove, and the artwork, the palette, the copy and the desktop theme are Rove's own. Nothing here uses Revolut's logo, wordmark, icons, images or fonts, and Rove is not affiliated with Revolut.

## Changing something

Edit `tokens.json` or the templates in `src/`, then run `./build.py` (needs `uv` and `rsvg-convert`). It rebuilds everything except this page. Never edit the generated files by hand.
