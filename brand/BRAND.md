# Rove brand

Rove is real Linux running locally on an iPad, for the day you leave the laptop at home. The brand should feel like that day: calm, bright, and ready to work.

## Principles

1. **One thing per surface.** One headline, one main action, plenty of space.
2. **Quiet frame, vivid moment.** The interface is near-black or white. Colour arrives in one strong place, usually the wave.
3. **Readable in the sun.** Text meets WCAG AA in both modes. Run `./check_contrast.py` after any colour change.
4. **Made for a finger.** Buttons are at least 36 px, menu rows 44 px, title bars 40 px.

## Mark

A shell tilde with the sun above it. `~` means home on every Linux machine, and it is also a wave. Home comes with you.

- `logo/mark-*.svg`, `logo/wordmark-*.svg` and `logo/lockup-*.svg`. Use the `dark` files on dark backgrounds and the `light` files on light ones.
- `logo/app-icon.svg` and `logo/app-icon.png` for the iPad app. iPadOS rounds the corners.
- Smallest size is 24 px for the mark and 90 px wide for the lockup. Leave clear space equal to the sun's diameter.
- Do not tilt it, outline it, or recolour the sun.

## Colour

All values live in `tokens.json`.

| Role | Dark | Light |
| --- | --- | --- |
| Base | `#0B1214` | `#FFFFFF` |
| Surface | `#141E21` | `#F0F5F4` |
| Raised | `#1E2B2F` | `#E3EBEA` |
| Text | `#F3F8F7` | `#0B1214` |
| Muted text | `#A3B5B7` | `#4A5E62` |
| Main action | `#F3F8F7` | `#0B1214` |
| Accent | `#2FD0C0` | `#006D68` |
| Danger | `#FF7F87` | `#B9203A` |

- The main button is solid white on dark and solid ink on light. Teal marks what is selected, focused or switched on.
- The sun, `#FF6A3D`, belongs to the logo and artwork. It never means a button, a warning or an error.
- The wave runs abyss, deep, tide, lagoon, shallows. Reverse the order on light backgrounds.

## Type

- **Schibsted Grotesk** for everything people read. Headlines are bold, tight (-3.5% tracking) and set solid.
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

Set the GTK theme and the labwc theme to `Rove` or `Rove-light`, and the interface font to Schibsted Grotesk 11. Rounded windows are a labwc setting, not a theme one, so add this to `rc.xml`:

```xml
<theme><name>Rove</name><cornerRadius>6</cornerRadius></theme>
```

GTK 3 is the main target, built on Adwaita. Plain GTK 4 apps are covered too. libadwaita apps ignore themes by design.

Wallpapers come in landscape (2752x2064) and portrait (2064x2752), dark and light.

## Inspiration, and what is ours

Revolut's design inspired the approach: a near-black and white base, tight grotesk headlines, pill buttons beside large rounded cards, one vivid colour moment, and very few words.

The tilde and sun mark, the wave artwork, the teal and orange palette, the typefaces, the copy and the desktop theme are Rove's own. Nothing here uses Revolut's logo, wordmark, icons, images or fonts, and Rove is not affiliated with Revolut.

## Changing something

Edit `tokens.json` or the templates in `src/`, then run `./build.py` (needs `uv` and `rsvg-convert`). It rebuilds everything except this page. Never edit the generated files by hand.
