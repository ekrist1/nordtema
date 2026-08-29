#!/bin/bash

# Remove everything install.sh added, leaving the theme itself in place.
#
# The base "nordtema" theme is left alone: remove it the usual way with
#   rm -rf ~/.config/omarchy/themes/nordtema
# after switching to another theme.

set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_ROOT="$HOME/.config/omarchy/themes"
SCRIPTS_DIR="$HOME/.config/omarchy/scripts"
MENU_FILE="$HOME/.config/omarchy/extensions/omarchy-menu.jsonc"
STATE_DIR="$HOME/.local/state/nordtema"

BEGIN_MARK="  // >>> nordtema (managed by install.sh) >>>"
END_MARK="  // <<< nordtema (managed by install.sh) <<<"

say() { printf '  %s\n' "$*"; }

echo "Removing Nordtema extras..."

# Stop and remove the day/night helper.
pkill -f "$SCRIPTS_DIR/nordtema-daynight-daemon" >/dev/null 2>&1 || true
rm -f "$SCRIPTS_DIR/nordtema-daynight" "$SCRIPTS_DIR/nordtema-daynight-daemon"
rm -f "$HOME/.config/omarchy/hooks/post-boot.d/nordtema-daynight"
rm -rf "$STATE_DIR"
say "day/night helper, hook and state"

# Sibling variant themes. If one of them is active, fall back to the base
# theme first so Omarchy is never left pointing at a directory that is gone.
current=$(cat "$HOME/.local/state/omarchy/current/theme.name" 2>/dev/null || true)
case "$current" in
nordtema-deep | nordtema-mono | nordtema-light)
  if [[ -d $THEME_ROOT/nordtema ]]; then
    omarchy theme set nordtema
  fi
  ;;
esac

for variant in deep mono light; do
  rm -rf "${THEME_ROOT:?}/nordtema-$variant"
done
say "variant themes"

# Menu entries.
if [[ -f $MENU_FILE ]]; then
  tmp=$(mktemp)
  awk -v b="$BEGIN_MARK" -v e="$END_MARK" '
    index($0, b) { skip = 1 }
    !skip { print }
    index($0, e) { skip = 0 }
  ' "$MENU_FILE" >"$tmp" && mv "$tmp" "$MENU_FILE"
  say "menu entries"
fi

# The nordtema command, only if it still points into this theme.
if [[ -L $HOME/.local/bin/nordtema && $(readlink -f "$HOME/.local/bin/nordtema") == "$SRC/bin/nordtema" ]]; then
  rm -f "$HOME/.local/bin/nordtema"
  say "nordtema command"
fi

# Bar-style section overrides, so the base theme falls back to Omarchy's
# generated shell.toml on the next theme set.
rm -f "$SRC"/shell.*.toml
say "bar style overrides"

echo
echo "Done. The nordtema theme itself is untouched; remove it with:"
echo "  rm -rf ~/.config/omarchy/themes/nordtema"
