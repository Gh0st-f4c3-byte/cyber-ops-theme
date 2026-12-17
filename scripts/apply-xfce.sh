#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Kali Linux Standard (XFCE4) Desktop Configurator
# =============================================================================
set -euo pipefail

MODE="${1:-apply}"
TEAM="${2:-purple}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HUD_BIN_DIR="$HOME/.local/bin"
BACKUP_DIR="$XDG_CFG/cyber-ops/backups"
BACKUP_FILE="$BACKUP_DIR/kali-xfce.env"
USER_UID="$(id -u)"

mkdir -p "$HUD_BIN_DIR" "$BACKUP_DIR"
[[ -f "$SCRIPT_DIR/kali-panel-hud.sh" ]] && install -m 0755 "$SCRIPT_DIR/kali-panel-hud.sh" "$HUD_BIN_DIR/cyber-ops-panel-hud"

cat > "$HUD_BIN_DIR/cyber-window-switcher" <<'EOF'
#!/usr/bin/env bash
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
command -v rofi >/dev/null 2>&1 && exec rofi -show window -theme "${XDG_CONFIG_HOME:-$HOME/.config}/rofi/cyber-ops.rasi"
EOF
chmod +x "$HUD_BIN_DIR/cyber-window-switcher"

if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -S "/run/user/${USER_UID}/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_UID}/bus"
fi

if [[ "$MODE" == "--restore" ]]; then
  if [[ -f "$BACKUP_FILE" ]] && command -v xfconf-query >/dev/null 2>&1; then
    # shellcheck disable=SC1090
    source "$BACKUP_FILE"
    [[ -n "${OLD_XFCE_THEME:-}" ]] && xfconf-query -c xsettings -p /Net/ThemeName -s "$OLD_XFCE_THEME" 2>/dev/null || true
    [[ -n "${OLD_XFWM_THEME:-}" ]] && xfconf-query -c xfwm4 -p /general/theme -s "$OLD_XFWM_THEME" 2>/dev/null || true
    xfconf-query -c xfce4-panel -p /panels -t int -s 1 --create 2>/dev/null || true
    xfconf-query -c xfce4-keyboard-shortcuts -p "/commands/custom/<Alt>Tab" -r 2>/dev/null || true
    xfconf-query -c xfce4-keyboard-shortcuts -p "/xfwm4/custom/<Alt>Tab" -n -t string -s "cycle_windows_key" 2>/dev/null || true
    xfce4-panel -r >/dev/null 2>&1 || true
  fi
  [[ -f "$BACKUP_DIR/helpers.rc.bak" ]] && cp -f "$BACKUP_DIR/helpers.rc.bak" "$XDG_CFG/xfce4/helpers.rc"
  exit 0
fi

# Default XFCE terminal -> Ghostty
if command -v ghostty >/dev/null 2>&1; then
  mkdir -p "$HOME/.local/share/xfce4/helpers" "$XDG_CFG/xfce4"
  cat > "$HOME/.local/share/xfce4/helpers/custom-Ghostty.desktop" <<'EOF'
[Desktop Entry]
NoDisplay=true
Version=1.0
Encoding=UTF-8
Type=X-XFCE-Helper
X-XFCE-Category=TerminalEmulator
X-XFCE-CommandsWithParameter=ghostty -e "%s"
Icon=com.mitchellh.ghostty
Name=Ghostty
X-XFCE-Commands=ghostty
EOF
  [[ -f "$XDG_CFG/xfce4/helpers.rc" && ! -f "$BACKUP_DIR/helpers.rc.bak" ]] && cp -f "$XDG_CFG/xfce4/helpers.rc" "$BACKUP_DIR/helpers.rc.bak"
  touch "$XDG_CFG/xfce4/helpers.rc"
  if grep -q '^TerminalEmulator=' "$XDG_CFG/xfce4/helpers.rc" 2>/dev/null; then
    sed -i 's|^TerminalEmulator=.*|TerminalEmulator=custom-Ghostty|' "$XDG_CFG/xfce4/helpers.rc"
  else
    echo "TerminalEmulator=custom-Ghostty" >> "$XDG_CFG/xfce4/helpers.rc"
  fi
fi

# Update Kali GenMon top-bar telemetry widget
mkdir -p "$XDG_CFG/xfce4/panel"
for genmon_rc in "$XDG_CFG"/xfce4/panel/genmon-*.rc; do
  [[ -f "$genmon_rc" ]] || continue
  [[ -f "$BACKUP_DIR/$(basename "$genmon_rc").bak" ]] || cp -f "$genmon_rc" "$BACKUP_DIR/$(basename "$genmon_rc").bak"
  cat > "$genmon_rc" <<EOF
Command=$HUD_BIN_DIR/cyber-ops-panel-hud
UseLabel=0
Text=(HUD)
UpdatePeriod=1000
Font=JetBrainsMono Nerd Font 9.5
EOF
done

command -v xfconf-query >/dev/null 2>&1 || exit 0
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && "${_CYBER_DBUS:-0}" != "1" ]] && command -v dbus-run-session >/dev/null 2>&1; then
  export _CYBER_DBUS=1
  exec dbus-run-session -- bash "$0" "$@"
fi

if [[ ! -f "$BACKUP_FILE" ]]; then
  {
    echo "OLD_XFCE_THEME=\"$(xfconf-query -c xsettings -p /Net/ThemeName 2>/dev/null || echo 'Kali-Dark')\""
    echo "OLD_XFWM_THEME=\"$(xfconf-query -c xfwm4 -p /general/theme 2>/dev/null || echo 'Kali-Dark')\""
  } > "$BACKUP_FILE"
fi

# Always use clean Kali-Dark + non-pink icon pack
if [[ -d "/usr/share/themes/Kali-Dark" ]]; then
  xfconf-query -c xsettings -p /Net/ThemeName -n -t string -s "Kali-Dark" 2>/dev/null || true
  xfconf-query -c xfwm4 -p /general/theme -n -t string -s "Kali-Dark" 2>/dev/null || true
fi
ICON_CAND="Flat-Remix-Blue-Dark"
[[ "$TEAM" == "red" && -d "/usr/share/icons/Flat-Remix-Red-Dark" ]] && ICON_CAND="Flat-Remix-Red-Dark"
[[ -d "/usr/share/icons/$ICON_CAND" ]] && xfconf-query -c xsettings -p /Net/IconThemeName -n -t string -s "$ICON_CAND" 2>/dev/null || true

for prop in $(xfconf-query -c xfce4-panel -l 2>/dev/null | grep -E '/plugin-[0-9]+/digital-time-format$' || true); do
  xfconf-query -c xfce4-panel -p "$prop" -n -t string -s "%Y-%m-%d %H:%M:%S" 2>/dev/null || true
done

# Compact bottom-left quick-launch pod (Panel 2)
mkdir -p "$XDG_CFG/xfce4/panel/launcher-901" "$XDG_CFG/xfce4/panel/launcher-902" \
         "$XDG_CFG/xfce4/panel/launcher-903" "$XDG_CFG/xfce4/panel/launcher-904" "$XDG_CFG/xfce4/panel/launcher-905"

TERM_EXEC="exo-open --launch TerminalEmulator"
command -v ghostty >/dev/null 2>&1 && TERM_EXEC="ghostty"

printf '[Desktop Entry]\nVersion=1.0\nType=Application\nName=Terminal\nExec=%s\nIcon=utilities-terminal\nTerminal=false\n' "$TERM_EXEC" > "$XDG_CFG/xfce4/panel/launcher-901/dock-terminal.desktop"
printf '[Desktop Entry]\nVersion=1.0\nType=Application\nName=Files\nExec=thunar\nIcon=system-file-manager\nTerminal=false\n' > "$XDG_CFG/xfce4/panel/launcher-902/dock-files.desktop"
printf '[Desktop Entry]\nVersion=1.0\nType=Application\nName=Browser\nExec=firefox\nIcon=firefox-esr\nTerminal=false\n' > "$XDG_CFG/xfce4/panel/launcher-903/dock-browser.desktop"
printf '[Desktop Entry]\nVersion=1.0\nType=Application\nName=Evidence HUD\nExec=%s/cyber-evidence toggle\nIcon=applets-screenshooter\nTerminal=false\n' "$HUD_BIN_DIR" > "$XDG_CFG/xfce4/panel/launcher-904/dock-evidence.desktop"
printf '[Desktop Entry]\nVersion=1.0\nType=Application\nName=Window Switcher\nExec=%s/cyber-window-switcher\nIcon=preferences-system-windows\nTerminal=false\n' "$HUD_BIN_DIR" > "$XDG_CFG/xfce4/panel/launcher-905/dock-switcher.desktop"

xfconf-query -c xfce4-panel -p /panels -n -a -t int -s 1 -t int -s 2 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/dark-mode -n -t bool -s true 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/position -n -t string -s "p=7;x=14;y=0" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/position-locked -n -t bool -s true 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/size -n -t uint -s 44 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/icon-size -n -t uint -s 28 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/length -n -t double -s 1 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/autohide-behavior -n -t uint -s 1 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/background-style -n -t uint -s 0 2>/dev/null || true

for pid in 901 902 903 904 905; do
  xfconf-query -c xfce4-panel -p "/plugins/plugin-${pid}" -n -t string -s "launcher" 2>/dev/null || true
done
xfconf-query -c xfce4-panel -p /plugins/plugin-901/items -n -a -t string -s "dock-terminal.desktop" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /plugins/plugin-902/items -n -a -t string -s "dock-files.desktop" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /plugins/plugin-903/items -n -a -t string -s "dock-browser.desktop" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /plugins/plugin-904/items -n -a -t string -s "dock-evidence.desktop" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /plugins/plugin-905/items -n -a -t string -s "dock-switcher.desktop" 2>/dev/null || true
xfconf-query -c xfce4-panel -p /panels/panel-2/plugin-ids -n -a -t int -s 901 -t int -s 902 -t int -s 903 -t int -s 904 -t int -s 905 2>/dev/null || true

# Shortcuts: Alt+Tab / Super+Tab -> Rofi HUD, Ctrl+Alt+E -> Evidence Widget
if command -v rofi >/dev/null 2>&1; then
  xfconf-query -c xfce4-keyboard-shortcuts -p "/xfwm4/custom/<Alt>Tab" -r 2>/dev/null || true
  xfconf-query -c xfce4-keyboard-shortcuts -p "/commands/custom/<Alt>Tab" -n -t string -s "$HUD_BIN_DIR/cyber-window-switcher" 2>/dev/null || true
  xfconf-query -c xfce4-keyboard-shortcuts -p "/commands/custom/<Super>Tab" -n -t string -s "$HUD_BIN_DIR/cyber-window-switcher" 2>/dev/null || true
fi
xfconf-query -c xfce4-keyboard-shortcuts -p "/commands/custom/<Primary><Alt>e" -n -t string -s "$HUD_BIN_DIR/cyber-evidence toggle" 2>/dev/null || true

xfce4-panel -r >/dev/null 2>&1 || true
echo "  ✔ Applied Kali XFCE desktop profile (${TEAM})."
