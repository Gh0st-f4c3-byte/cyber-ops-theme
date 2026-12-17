#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Automatic Wallpaper Rotator (rotates on every reboot/login)
# Cycles through all minimalist Sun Tzu wallpapers for the active team profile.
# =============================================================================
set -euo pipefail

XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_FILE="$XDG_CFG/cyber-ops/state"
INDEX_FILE="$XDG_CFG/cyber-ops/wall_index"
WALL_DIR="$HOME/.local/share/cyber-ops-theme/wallpapers"
USER_UID="$(id -u)"

CYBER_TEAM="purple"
if [[ -r "$STATE_FILE" ]]; then
  VAL="$(awk -F= '$1=="CYBER_TEAM"{print $2; exit}' "$STATE_FILE" 2>/dev/null || true)"
  [[ "$VAL" =~ ^(purple|red|blue)$ ]] && CYBER_TEAM="$VAL"
fi

# Collect team wallpapers (+ any optional user custom images in wallpapers/custom/)
WALLS=()
shopt -s nullglob
for f in "$WALL_DIR/${CYBER_TEAM}"-*.png "$WALL_DIR"/custom/*.png "$WALL_DIR"/custom/*.jpg; do
  WALLS+=("$f")
done
shopt -u nullglob

(( ${#WALLS[@]} == 0 )) && exit 0

IDX=0
if [[ -r "$INDEX_FILE" ]]; then
  RAW_IDX="$(cat "$INDEX_FILE" 2>/dev/null || echo 0)"
  [[ "$RAW_IDX" =~ ^[0-9]+$ ]] && IDX="$RAW_IDX"
fi

SELECTED="${WALLS[$(( IDX % ${#WALLS[@]} ))]}"
mkdir -p "$XDG_CFG/cyber-ops"
echo "$(( (IDX + 1) % ${#WALLS[@]} ))" > "$INDEX_FILE"

if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -S "/run/user/${USER_UID}/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_UID}/bus"
fi

apply_now() {
  local img="$1"
  if command -v gsettings >/dev/null 2>&1 && [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* || -n "$(command -v gnome-shell || true)" ]]; then
    gsettings set org.gnome.desktop.background picture-uri "file://$img" 2>/dev/null || true
    gsettings set org.gnome.desktop.background picture-uri-dark "file://$img" 2>/dev/null || true
    gsettings set org.gnome.desktop.background picture-options 'zoom' 2>/dev/null || true
  fi
  if command -v xfconf-query >/dev/null 2>&1; then
    for prop in $(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E '(last-image|image-path)$' || true); do
      xfconf-query -c xfce4-desktop -p "$prop" -n -t string -s "$img" 2>/dev/null || true
    done
    for mon in monitor0 monitorVirtual1 monitorVirtual-1 monitorHDMI-1 monitoreDP-1; do
      xfconf-query -c xfce4-desktop -p "/backdrop/screen0/${mon}/workspace0/last-image" -n -t string -s "$img" 2>/dev/null || true
      xfconf-query -c xfce4-desktop -p "/backdrop/screen0/${mon}/workspace0/image-style" -n -t int -s 5 2>/dev/null || true
    done
  fi
}

if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && command -v dbus-run-session >/dev/null 2>&1; then
  dbus-run-session -- bash -c "$(declare -f apply_now); apply_now \"$SELECTED\"" 2>/dev/null || true
else
  apply_now "$SELECTED"
fi

echo "$SELECTED"
