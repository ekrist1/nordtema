#!/bin/bash

# Nordtema installer.
#
# `omarchy theme install` already gives you the Slate variant. This script adds
# the rest:
#
#   * registers Deep, Mono and Light as sibling themes, so they appear in the
#     normal Omarchy theme picker and the theme-cycle keybind
#   * renders the chosen bar style into every variant
#   * adds a "Nordtema" section to the Omarchy menu
#   * installs the day/night background helper and its post-boot hook
#
# Safe to re-run: every step replaces what it wrote last time and nothing else.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_ROOT="$HOME/.config/omarchy/themes"
SCRIPTS_DIR="$HOME/.config/omarchy/scripts"
MENU_FILE="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"
DEFAULT_MENU="${OMARCHY_PATH:-/usr/share/omarchy}/default/omarchy/omarchy-menu.jsonc"
STATE_DIR="$HOME/.local/state/nordtema"
LOCAL_BIN="$HOME/.local/bin"
NORDTEMA="$SRC/bin/nordtema"

BEGIN_MARK="  // >>> nordtema (managed by install.sh) >>>"
END_MARK="  // <<< nordtema (managed by install.sh) <<<"

VARIANTS=(slate deep mono light)

say() { printf '  %s\n' "$*"; }

for tool in jq curl awk; do
  command -v "$tool" >/dev/null || {
    echo "nordtema: '$tool' is required but not installed." >&2
    exit 1
  }
done

[[ -d $SRC/variants ]] || {
  echo "nordtema: run this script from inside the installed theme, e.g." >&2
  echo "  bash ~/.config/omarchy/themes/nordtema/install.sh" >&2
  exit 1
}

echo "Installing Nordtema..."

# ------------------------------------------------------- resolving wallpapers
# Images live in backgrounds/ (the Slate set, already active on a bare theme
# install) or wallpapers/ (everything only the other variants use). Each image
# exists in exactly one of the two. Installed copies carry an `N-` order
# prefix, so a lookup accepts a bare name or a prefixed one; that is what makes
# re-running this script a no-op.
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

# Hard-link where possible, so four variants sharing a wallpaper cost the disk
# space of one; fall back to a copy across filesystems.
link_image() {
  ln -f "$1" "$2" 2>/dev/null || cp -f "$1" "$2"
}

# Built into a sibling directory and swapped in, so a failure part-way through
# leaves the existing backgrounds intact.
build_backgrounds() {
  local variant="$1" dest="$2" name src i=0
  rm -rf "$dest.new"
  mkdir -p "$dest.new"
  while read -r name; do
    [[ -z $name || $name == \#* ]] && continue
    if ! src=$(resolve_image "$name"); then
      say "warning: $variant references a missing image: $name"
      continue
    fi
    link_image "$src" "$dest.new/$i-$name"
    i=$((i + 1))
  done <"$SRC/variants/$variant/backgrounds.list"
  rm -rf "$dest"
  mv "$dest.new" "$dest"
}

# The shipped map is written against bare image names; installed files carry an
# order prefix. Rewrite it to match what actually landed on disk.
build_daynight_map() {
  local variant="$1" dest="$2" day night d n
  : >"$dest/daynight.map"
  while read -r day night; do
    [[ -z $day || $day == \#* ]] && continue
    d=$(find "$dest/backgrounds" -maxdepth 1 -name "*-$day" -printf '%f\n' 2>/dev/null | head -1)
    n=$(find "$dest/backgrounds" -maxdepth 1 -name "*-$night" -printf '%f\n' 2>/dev/null | head -1)
    [[ -n $d && -n $n ]] && echo "$d $n" >>"$dest/daynight.map"
  done <"$SRC/variants/$variant/daynight.map"
}

# ------------------------------------------------------------------- variants
# Slate is the repo itself (theme slug "nordtema"); the others are generated
# sibling theme directories, which makes them ordinary user themes rather than
# clones, and so unrestricted by the installed-theme file filter.
for variant in "${VARIANTS[@]}"; do
  if [[ $variant == slate ]]; then
    dest="$SRC"
  else
    dest="$THEME_ROOT/nordtema-$variant"
    mkdir -p "$dest"
  fi

  cp -f "$SRC/variants/$variant/colors.toml" "$dest/colors.toml"
  cp -f "$SRC/variants/$variant/icons.theme" "$dest/icons.theme"
  [[ -f $SRC/variants/$variant/preview.png ]] &&
    cp -f "$SRC/variants/$variant/preview.png" "$dest/preview.png"

  # Slate's backgrounds/ ships correct and ordered; rebuilding it would only
  # churn the git working tree.
  [[ $variant == slate ]] || build_backgrounds "$variant" "$dest/backgrounds"
  build_daynight_map "$variant" "$dest"

  say "variant: $(basename "$dest")"
done

# ------------------------------------------------------------ day/night helper
mkdir -p "$SCRIPTS_DIR" "$STATE_DIR" "$HOME/.local/state/omarchy"
install -m 755 "$SRC/bin/nordtema-daynight" "$SCRIPTS_DIR/nordtema-daynight"
install -m 755 "$SRC/bin/nordtema-daynight-daemon" "$SCRIPTS_DIR/nordtema-daynight-daemon"
omarchy hook install post-boot "$SRC/hooks/post-boot.d/nordtema-daynight" >/dev/null
say "day/night helper + post-boot hook"

# -------------------------------------------------------------- nordtema CLI
chmod +x "$SRC"/bin/*
if mkdir -p "$LOCAL_BIN" 2>/dev/null; then
  ln -sf "$NORDTEMA" "$LOCAL_BIN/nordtema"
  say "nordtema command -> $LOCAL_BIN/nordtema"
fi

# ------------------------------------------------------------- menu entries
# The block is delimited so a re-run replaces it rather than stacking copies.
menu_parent=appearance
menu_label=Appearance
if grep -Eq '^[[:space:]]*"style"[[:space:]]*:' "$DEFAULT_MENU" 2>/dev/null; then
  menu_parent=style
  menu_label=Style
fi

if [[ -f $MENU_FILE ]]; then
  menu_target=$(readlink -f "$MENU_FILE")
  merged=$(mktemp "$menu_target.XXXXXX")

  # Prepend to the object so existing entries do not need a trailing comma.
  if awk -v b="$BEGIN_MARK" -v e="$END_MARK" -v parent="$menu_parent" \
    -v entries="$SRC/menu/nordtema.jsonc" '
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    skip { next }
    !inserted && match($0, /^[[:space:]]*\{/) {
      rest = substr($0, RLENGTH + 1)
      print substr($0, 1, RLENGTH)
      print b
      while ((getline entry < entries) > 0) {
        sub(/^  "appearance\./, "  \"" parent ".", entry)
        print entry
      }
      close(entries)
      print e
      if (rest != "") print rest
      inserted = 1
      next
    }
    { print }
    END { if (!inserted) exit 1 }
  ' "$menu_target" >"$merged"; then
    mv "$merged" "$menu_target"
    say "menu entries under $menu_label -> Nordtema"
  else
    say "warning: could not find the menu object in $MENU_FILE; skipped menu entries"
    rm -f "$merged"
  fi
else
  say "warning: $MENU_FILE not found; skipped menu entries"
fi

# ---------------------------------------------------------------- bar style
# Keep whatever style is already chosen; default to solid on a first install.
bar_style=$(cat "$STATE_DIR/bar" 2>/dev/null || echo solid)
NORDTEMA_SRC="$SRC" "$NORDTEMA" bar set "$bar_style" >/dev/null
say "bar style: $bar_style"

cat <<DONE

Nordtema installed.

  Omarchy menu  ->  $menu_label  ->  Nordtema      variants, bar styles, day/night
  nordtema variant set deep                   or from the terminal

Variants are themes in their own right, so they also show up in the theme
picker and the theme-cycle keybind:

  nordtema   nordtema-deep   nordtema-mono   nordtema-light
DONE
