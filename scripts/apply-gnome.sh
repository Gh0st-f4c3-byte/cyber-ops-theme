#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Ubuntu (GNOME) Desktop Configurator
# =============================================================================
set -euo pipefail

MODE="${1:-apply}"
TEAM="${2:-purple}"
XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$XDG_CFG/cyber-ops/backups"
BACKUP_FILE="$BACKUP_DIR/ubuntu-gnome.env"
HUD_BIN_DIR="$HOME/.local/bin"
USER_UID="$(id -u)"

case "$TEAM" in
  red)  ACCENT_NAME="red";    DOT_HEX="#ff003c"; DOCK_BG="#080608" ;;
  blue) ACCENT_NAME="blue";   DOT_HEX="#00e5ff"; DOCK_BG="#05080f" ;;
  *)    ACCENT_NAME="purple"; DOT_HEX="#7c3aed"; DOCK_BG="#07080d" ;;
esac

command -v gsettings >/dev/null 2>&1 || exit 0

if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && -S "/run/user/${USER_UID}/bus" ]]; then
  export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${USER_UID}/bus"
fi
if [[ -z "${DBUS_SESSION_BUS_ADDRESS:-}" && "${_CYBER_DBUS:-0}" != "1" ]] && command -v dbus-run-session >/dev/null 2>&1; then
  export _CYBER_DBUS=1
  exec dbus-run-session -- bash "$0" "$@"
fi

mkdir -p "$BACKUP_DIR"

if [[ "$MODE" == "--restore" ]]; then
  if [[ -f "$BACKUP_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$BACKUP_FILE"
    [[ -n "${OLD_COLOR_SCHEME:-}" ]] && gsettings set org.gnome.desktop.interface color-scheme "$OLD_COLOR_SCHEME" 2>/dev/null || true
    [[ -n "${OLD_GTK_THEME:-}" ]]    && gsettings set org.gnome.desktop.interface gtk-theme "$OLD_GTK_THEME" 2>/dev/null || true
    [[ -n "${OLD_ACCENT:-}" ]]       && gsettings set org.gnome.desktop.interface accent-color "$OLD_ACCENT" 2>/dev/null || true
    [[ -n "${OLD_BG_URI:-}" ]]       && gsettings set org.gnome.desktop.background picture-uri "$OLD_BG_URI" 2>/dev/null || true
    [[ -n "${OLD_BG_DARK:-}" ]]      && gsettings set org.gnome.desktop.background picture-uri-dark "$OLD_BG_DARK" 2>/dev/null || true
    [[ -n "${OLD_FAV_APPS:-}" ]]     && gsettings set org.gnome.shell favorite-apps "$OLD_FAV_APPS" 2>/dev/null || true
    gsettings reset org.gnome.shell.extensions.dash-to-dock dock-position 2>/dev/null || true
    gsettings reset org.gnome.shell.extensions.dash-to-dock extend-height 2>/dev/null || true
    gsettings reset org.gnome.desktop.wm.keybindings switch-windows 2>/dev/null || true
    gsettings reset org.gnome.desktop.wm.keybindings switch-applications 2>/dev/null || true
    USER_THEME_SCHEMA="/usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com/schemas"
    if [[ -d "$USER_THEME_SCHEMA" ]]; then
      gsettings --schemadir "$USER_THEME_SCHEMA" reset org.gnome.shell.extensions.user-theme name 2>/dev/null || true
    fi
    rm -f "$XDG_CFG/xdg-terminals.list"
  fi
  exit 0
fi

if [[ ! -f "$BACKUP_FILE" ]]; then
  {
    echo "OLD_COLOR_SCHEME=$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null || echo "'default'")"
    echo "OLD_GTK_THEME=$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null || echo "'Yaru-dark'")"
    echo "OLD_ACCENT=$(gsettings get org.gnome.desktop.interface accent-color 2>/dev/null || echo "'orange'")"
    echo "OLD_BG_URI=$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null || echo "''")"
    echo "OLD_BG_DARK=$(gsettings get org.gnome.desktop.background picture-uri-dark 2>/dev/null || echo "''")"
    echo "OLD_FAV_APPS=\"$(gsettings get org.gnome.shell favorite-apps 2>/dev/null | sed 's/"/\\"/g' || echo '')\""
  } > "$BACKUP_FILE"
fi

gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
gsettings set org.gnome.desktop.interface accent-color "$ACCENT_NAME" 2>/dev/null || true
if [[ -d "/usr/share/themes/Yaru-${ACCENT_NAME}-dark" ]]; then
  gsettings set org.gnome.desktop.interface gtk-theme "Yaru-${ACCENT_NAME}-dark" 2>/dev/null || true
else
  gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark' 2>/dev/null || true
fi

# Forensic clock with seconds in top bar
gsettings set org.gnome.desktop.interface clock-show-seconds true 2>/dev/null || true
gsettings set org.gnome.desktop.interface clock-show-date true 2>/dev/null || true
gsettings set org.gnome.desktop.interface clock-show-weekday true 2>/dev/null || true

# Minimalist floating bottom dock
if gsettings list-schemas 2>/dev/null | grep -q 'org.gnome.shell.extensions.dash-to-dock'; then
  gsettings set org.gnome.shell.extensions.dash-to-dock dock-position 'BOTTOM' 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock extend-height false 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock dock-fixed false 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock autohide true 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock intellihide true 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock dash-max-icon-size 40 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock show-trash false 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock show-mounts false 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock transparency-mode 'FIXED' 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock background-opacity 0.86 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock custom-background-color true 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock background-color "$DOCK_BG" 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock custom-theme-customize-running-dots true 2>/dev/null || true
  gsettings set org.gnome.shell.extensions.dash-to-dock custom-theme-running-dots-color "$DOT_HEX" 2>/dev/null || true
fi

# Activate native Cyber-Ops GNOME Shell User Theme (Top Bar, Dock, Menus & Wayland Alt+Tab HUD)
USER_THEME_UUID="user-theme@gnome-shell-extensions.gcampax.github.com"
USER_THEME_SCHEMA="/usr/share/gnome-shell/extensions/${USER_THEME_UUID}/schemas"
if [[ -d "$USER_THEME_SCHEMA" ]]; then
  gsettings set org.gnome.shell disable-user-extensions false 2>/dev/null || true
  command -v gnome-extensions >/dev/null 2>&1 && gnome-extensions enable "$USER_THEME_UUID" 2>/dev/null || true
  python3 - "$USER_THEME_UUID" <<'PY' 2>/dev/null || true
import ast, subprocess, sys
uuid = sys.argv[1]
raw = subprocess.check_output(["gsettings", "get", "org.gnome.shell", "enabled-extensions"], text=True).strip()
if raw.startswith("@as "): raw = raw[4:].strip()
exts = ast.literal_eval(raw) if raw else []
if isinstance(exts, list) and uuid not in exts:
    exts.append(uuid)
    subprocess.run(["gsettings", "set", "org.gnome.shell", "enabled-extensions", repr(exts)], check=False)
PY
  # Toggle reset -> Cyber-Ops so running GNOME Shell reloads CSS immediately
  gsettings --schemadir "$USER_THEME_SCHEMA" set org.gnome.shell.extensions.user-theme name '' 2>/dev/null || true
  gsettings --schemadir "$USER_THEME_SCHEMA" set org.gnome.shell.extensions.user-theme name 'Cyber-Ops' 2>/dev/null || true
fi

# Direct per-window Alt+Tab switching inside our Cyberpunk GNOME Shell HUD
gsettings set org.gnome.desktop.wm.keybindings switch-windows "['<Alt>Tab']" 2>/dev/null || true
gsettings set org.gnome.desktop.wm.keybindings switch-windows-backward "['<Shift><Alt>Tab']" 2>/dev/null || true
gsettings set org.gnome.desktop.wm.keybindings switch-applications "['<Super>Tab']" 2>/dev/null || true

# Global Ctrl+Alt+E shortcut for floating Web Evidence HUD
python3 - "$HUD_BIN_DIR/cyber-evidence" <<'PY' 2>/dev/null || true
import ast, subprocess, sys
bin_path = sys.argv[1]
slot = "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/cyber-evidence/"
schema_list = "org.gnome.settings-daemon.plugins.media-keys"
schema_item = f"org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:{slot}"
raw = subprocess.check_output(["gsettings", "get", schema_list, "custom-keybindings"], text=True).strip()
if raw.startswith("@as "): raw = raw[4:].strip()
bindings = ast.literal_eval(raw) if raw else []
if not isinstance(bindings, list): bindings = []
if slot not in bindings:
    bindings.append(slot)
    subprocess.run(["gsettings", "set", schema_list, "custom-keybindings", repr(bindings)], check=False)
subprocess.run(["gsettings", "set", schema_item, "name", "Cyber-Ops Evidence HUD"], check=False)
subprocess.run(["gsettings", "set", schema_item, "command", f"{bin_path} toggle"], check=False)
subprocess.run(["gsettings", "set", schema_item, "binding", "<Control><Alt>e"], check=False)
PY

if command -v ghostty >/dev/null 2>&1; then
  printf 'com.mitchellh.ghostty.desktop\n' > "$XDG_CFG/xdg-terminals.list"
  gsettings set org.gnome.desktop.default-applications.terminal exec 'ghostty' 2>/dev/null || true
  gsettings set org.gnome.desktop.default-applications.terminal exec-arg '' 2>/dev/null || true
fi

python3 - <<'PY' 2>/dev/null || true
import ast, shutil, subprocess
raw = subprocess.check_output(["gsettings", "get", "org.gnome.shell", "favorite-apps"], text=True).strip()
if raw.startswith("@as "): raw = raw[4:].strip()
apps = ast.literal_eval(raw) if raw else []
if isinstance(apps, list):
    apps = [a for a in apps if a not in ("org.gnome.Terminal.desktop", "org.gnome.Ptyxis.desktop")]
    if shutil.which("ghostty") and "com.mitchellh.ghostty.desktop" not in apps:
        apps.insert(0, "com.mitchellh.ghostty.desktop")
    if "cyber-ops-evidence.desktop" not in apps:
        apps.append("cyber-ops-evidence.desktop")
    subprocess.run(["gsettings", "set", "org.gnome.shell", "favorite-apps", repr(apps)], check=False)
PY

echo "  ✔ Applied Ubuntu GNOME desktop profile (${TEAM})."
