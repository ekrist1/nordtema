#!/bin/bash

# Regenerate variants/<name>/preview.png.
#
# Each preview is a synthetic desktop: the variant's first wallpaper, the bar
# rendered in the variant's bar colors, and a terminal card showing the palette
# against the real background. Run it after changing a palette or a wallpaper
# list. Requires ImageMagick.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W=1800
H=1012
# ImageMagick wants a file, not a fontconfig family name.
FONT=$(fc-match "JetBrainsMono Nerd Font:style=Regular" -f "%{file}")
[[ -f $FONT ]] || FONT=$(fc-match "monospace" -f "%{file}")

command -v magick >/dev/null || {
  echo "make-previews: ImageMagick (magick) is required." >&2
  exit 1
}

color() {
  awk -v k="$2" '
    $1 == k { gsub(/"/, "", $3); print $3; exit }
  ' "$1"
}

resolve_image() {
  local name="$1" dir hit
  for dir in "$SRC/backgrounds" "$SRC/wallpapers"; do
    [[ -f $dir/$name ]] && {
      echo "$dir/$name"
      return 0
    }
    hit=$(find "$dir" -maxdepth 1 -name "*-$name" -print -quit 2>/dev/null)
    [[ -n $hit ]] && {
      echo "$hit"
      return 0
    }
  done
  return 1
}

for variant in slate deep mono light; do
  dir="$SRC/variants/$variant"
  colors="$dir/colors.toml"

  bg=$(color "$colors" background)
  fg=$(color "$colors" foreground)
  dim=$(color "$colors" dark_foreground)
  accent=$(color "$colors" accent)
  lighter=$(color "$colors" lighter_background)

  wallpaper=$(resolve_image "$(head -1 "$dir/backgrounds.list")")
  count=$(grep -cve '^\s*$' -e '^\s*#' "$dir/backgrounds.list")

  # Terminal card, drawn separately then composited with a soft shadow.
  card=$(mktemp --suffix=.png)
  magick -size 1080x600 "xc:$bg" \
    -fill "$lighter" -draw "rectangle 0,0 1080,44" \
    -font "$FONT" -pointsize 19 \
    -fill "$dim" -annotate +28+29 "nordtema — $variant" \
    -fill "$accent" -annotate +900+29 "$(printf '%-8s' "$variant")" \
    "$card"

  # Palette swatches: one row of the eight base hues, one of the brights.
  x=40
  args=()
  for key in red orange yellow green cyan blue magenta brown; do
    c=$(color "$colors" "$key")
    args+=(-fill "$c" -draw "roundrectangle $x,88 $((x + 104)),172 8,8")
    x=$((x + 124))
  done
  x=40
  for key in bright_red orange bright_yellow bright_green bright_cyan bright_blue bright_magenta muted; do
    c=$(color "$colors" "$key")
    args+=(-fill "$c" -draw "roundrectangle $x,188 $((x + 104)),248 8,8")
    x=$((x + 124))
  done
  magick "$card" "${args[@]}" "$card"

  # A few lines of terminal-ish text so contrast is visible, not just asserted.
  magick "$card" -font "$FONT" -pointsize 22 \
    -fill "$accent" -annotate +40+320 "~" \
    -fill "$dim" -annotate +72+320 "❯" \
    -fill "$fg" -annotate +104+320 "nordtema variant set $variant" \
    -fill "$dim" -annotate +40+364 "  mode        $(color "$colors" mode 2>/dev/null || echo dark)" \
    -fill "$fg" -annotate +40+404 "  background  $bg" \
    -fill "$fg" -annotate +40+444 "  foreground  $fg" \
    -fill "$accent" -annotate +40+484 "  accent      $accent" \
    -fill "$dim" -annotate +40+536 "  $count wallpapers · 5 bar styles · day/night" \
    "$card"

  # The bar is built as its own layer. Drawing it inline would leave it sharing
  # a -gravity setting with the centred card composite below, which silently
  # moves the bar text off the strip.
  bar=$(mktemp --suffix=.png)
  magick -size "${W}x46" "xc:$bg" -font "$FONT" -pointsize 20 -gravity NorthWest \
    -fill "$fg" -annotate +24+14 "󰣇    1  2  3  4" \
    -fill "$fg" -annotate +840+14 "Friday 12:47" \
    -fill "$dim" -annotate +1590+14 "󰤨  󰂯  󰕾  󰐥" \
    "$bar"

  magick "$wallpaper" -resize "${W}x${H}^" -gravity center -extent "${W}x${H}" \
    \( "$card" -bordercolor "$lighter" -border 1 \) -gravity center -geometry +0+40 -composite \
    "$bar" -gravity NorthWest -geometry +0+0 -composite \
    "$dir/preview.png"

  rm -f "$card" "$bar"
  echo "  wrote variants/$variant/preview.png"
done

# Slate is the base theme, so its preview also lives at the repo root where
# Omarchy and GitHub look for it.
cp -f "$SRC/variants/slate/preview.png" "$SRC/preview.png"
echo "  wrote preview.png (slate)"
