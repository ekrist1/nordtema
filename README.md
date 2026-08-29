<p align="center">
  <img src="./preview.png" alt="Nordtema — Slate" width="820" />
</p>

<h1 align="center">Nordtema</h1>

<p align="center">
  <em>A cold, quiet theme for <a href="https://omarchy.org/">Omarchy</a> 4 — four palettes, five bar styles, and backgrounds that follow the sun.</em>
</p>

<p align="center">
  <em>#dark · #light · #gray · #nordic · #day-night</em>
</p>

---

Nordtema is built around one idea: a desktop should be quiet. The palettes are
sampled from the wallpapers rather than picked from a color wheel, so the bar,
the terminal and the window borders sit *inside* the picture instead of on top
of it.

It ships four variants that share a family resemblance — three dark, one light
— and five bar styles that are independent of them. Pick a palette and a bar
shape separately; every combination works.

## Install

```bash
omarchy theme install https://github.com/ekrist1/nordtema
bash ~/.config/omarchy/themes/nordtema/install.sh
```

The first command installs and applies **Slate**. The second registers the
other three variants as themes in their own right, adds a *Nordtema* section to
the Omarchy menu, and installs the day/night helper.

The installer is safe to re-run and touches nothing it did not write.
`bash ~/.config/omarchy/themes/nordtema/uninstall.sh` removes all of it again.

Requires Omarchy 4, plus `jq` and `curl` (both already present on a stock
install).

## Variants

| Variant | Slug | Feel |
|---|---|---|
| **Slate** | `nordtema` | Cool blue-gray. Overcast roads and rain-lit cities. The default. |
| **Deep** | `nordtema-deep` | Near-black with a violet cast. Low glare, for night work and OLED. |
| **Mono** | `nordtema-mono` | Neutral grayscale chrome with a single blood-red accent. |
| **Light** | `nordtema-light` | Snow and paper. Cool, never cream, so it still reads as Nordtema. |

<p align="center">
  <img src="./variants/deep/preview.png" alt="Deep" width="400" />
  <img src="./variants/mono/preview.png" alt="Mono" width="400" />
  <br />
  <img src="./variants/light/preview.png" alt="Light" width="400" />
  <img src="./variants/slate/preview.png" alt="Slate" width="400" />
</p>

Because each variant is a real Omarchy theme, all four show up in the theme
picker and in the theme-cycle keybind — not just in Nordtema's own menu.

Mono is worth a note. The desktop chrome is genuinely hueless, but the sixteen
ANSI colors are kept faintly tinted rather than gray, so `git diff` and `ls`
stay readable. Only the accent is fully saturated.

## Bar styles

| Style | What changes |
|---|---|
| **Solid** | Opaque bar at full width. The default. |
| **Floating** | Transparent bar, translucent popups, menu and launcher. |
| **Compact** | Thinner bar, smaller type, tighter spacing. |
| **Vertical** | Bar down the left edge, with a stacked clock. |
| **Dock** | Transparent bar along the bottom edge, taller and roomier. |

A bar style is rendered into *every* variant when you set it, so switching
palette keeps the bar shape you chose.

**Dock** is worth a word on what it is and isn't. Omarchy's bar anchors to both
ends of its axis and exposes no margin or corner radius, so a detached,
rounded, content-width dock is not something a theme can configure — that would
take a replacement bar plugin. What Dock does instead is drop the bar to the
bottom edge, make it transparent, and give it height and breathing room, so the
widgets read as floating along the bottom of the wallpaper rather than sitting
in a bar. Transparency also switches the shell to its auto-contrast bar text,
so the widgets stay legible over a light or busy background.

## Using it

Everything is under **Super + Space → Style → Nordtema**:

```
Style
└── Nordtema
    ├── Variant                Slate · Deep · Mono · Light
    ├── Bar Style              Solid · Floating · Compact · Vertical · Dock
    └── Day / Night Backgrounds
```

The same thing from a terminal:

```bash
nordtema variant set deep
nordtema bar set floating
nordtema daynight toggle

nordtema variant list      # * marks the active one
nordtema bar current
```

## Day / night backgrounds

Each variant pairs some of its wallpapers as day and night counterparts. With
day/night switching on, the background moves to the night half of its pair at
sunset and back at sunrise.

It stays out of your way:

- It only ever moves *between the two halves of a pair*. A wallpaper you picked
  yourself from the image picker is never touched.
- It does nothing unless a Nordtema variant is the active theme.
- It reconciles on start, so a laptop that was asleep across sunset wakes up
  with the right background.

Sunrise and sunset come from Open-Meteo, for the location configured for the
Omarchy weather panel, or detected from your IP when none is set. That daily
lookup is the only network access Nordtema makes.

A `post-boot` hook restarts the daemon at login. Its log is at
`~/.local/state/omarchy/nordtema-daynight.log`.

## Backgrounds

Thirteen painterly landscapes, curated for the palettes rather than the other
way round — rain-lit cities, fog forests, snowfields, overcast roads. Each
variant gets the subset that suits it, so the picker only ever offers
backgrounds that actually match the colors on screen.

They are hard-linked between variants, so all four cost the disk space of one.

To add your own to a variant, drop it in
`~/.config/omarchy/backgrounds/nordtema-<variant>/` — that is Omarchy's own
per-theme background directory, and Nordtema leaves it alone.

## Layout

```
colors.toml            Slate's palette — the theme Omarchy applies on install
backgrounds/           Slate's wallpapers, already ordered
wallpapers/            wallpapers only the other variants use
variants/<name>/       palette, icon theme, wallpaper list, day/night pairs
bars/<style>/          shell.<section>.tpl overrides + the shell.json patch
bin/nordtema           the CLI behind the menu entries
menu/nordtema.jsonc    the menu block install.sh merges
install.sh
uninstall.sh
tools/make-previews.sh regenerates every preview.png
```

Bar styles are shipped as `shell.<section>.tpl` templates rather than a whole
`shell.toml`. Omarchy merges a theme's `shell.<section>.toml` into the
`shell.toml` it generates from `colors.toml`, so a bar style only has to
describe the handful of keys it actually changes — and it picks up each
variant's colors on the way through.

## Credits

Wallpapers are collected work by other artists — see
[ATTRIBUTION.md](./ATTRIBUTION.md).

Theme code is MIT licensed; see [LICENSE](./LICENSE). The license covers the
palettes, scripts and configuration, not the wallpapers.
