#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Multi-OS Installer for Ubuntu (GNOME) & Kali Linux (XFCE)
# =============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
XDG_CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
CYBER_CFG="$XDG_CFG/cyber-ops"
GHOSTTY_DIR="$XDG_CFG/ghostty"
OMP_DIR="$XDG_CFG/oh-my-posh"
GTK3_DIR="$XDG_CFG/gtk-3.0"
GTK4_DIR="$XDG_CFG/gtk-4.0"
AUTOSTART_DIR="$XDG_CFG/autostart"
SHARE_DIR="$HOME/.local/share/cyber-ops-theme"
APPS_DIR="$HOME/.local/share/applications"
FONT_DIR="$HOME/.local/share/fonts/JetBrainsMonoNerdFont"
LOCAL_BIN="$HOME/.local/bin"
BACKUP_ROOT="$CYBER_CFG/backups"
ZSHRC="$HOME/.zshrc"
TMUX_CONF="$HOME/.tmux.conf"
STAMP="$(date +%Y%m%d_%H%M%S)"
TARGET_USER="${USER:-$(id -un)}"

MARKER_START="# >>> CYBER-OPS-THEME START >>>"
MARKER_END="# <<< CYBER-OPS-THEME END <<<"

INSTALL_DESKTOP=1
INSTALL_BOOT=1
INSTALL_DEPS=1
ROTATE_WALLPAPERS=1
CUSTOM_WALLPAPER=""
OPERATOR_ALIAS="operator"
OPERATOR_TEAM="purple"
ACTION="install"

# Preserve existing alias/team if re-running without explicit flags
if [[ -r "$CYBER_CFG/state" ]]; then
  SAVED_A="$(awk -F= '$1=="CYBER_ALIAS"{print $2; exit}' "$CYBER_CFG/state" 2>/dev/null || true)"
  SAVED_T="$(awk -F= '$1=="CYBER_TEAM"{print $2; exit}' "$CYBER_CFG/state" 2>/dev/null || true)"
  [[ -n "$SAVED_A" ]] && OPERATOR_ALIAS="$SAVED_A"
  [[ "$SAVED_T" =~ ^(purple|red|blue)$ ]] && OPERATOR_TEAM="$SAVED_T"
fi

while (( $# > 0 )); do
  case "$1" in
    --alias)
      OPERATOR_ALIAS="${2:-}"
      [[ -z "$OPERATOR_ALIAS" ]] && { echo "Error: --alias requires a value"; exit 1; }
      shift 2 ;;
    --alias=*) OPERATOR_ALIAS="${1#*=}"; shift ;;
    --team)
      OPERATOR_TEAM="${2:-}"; OPERATOR_TEAM="${OPERATOR_TEAM,,}"
      [[ "$OPERATOR_TEAM" =~ ^(purple|red|blue)$ ]] || { echo "Error: --team must be purple, red, or blue"; exit 1; }
      shift 2 ;;
    --team=*)
      OPERATOR_TEAM="${1#*=}"; OPERATOR_TEAM="${OPERATOR_TEAM,,}"
      [[ "$OPERATOR_TEAM" =~ ^(purple|red|blue)$ ]] || { echo "Error: --team must be purple, red, or blue"; exit 1; }
      shift ;;
    --wallpaper)      CUSTOM_WALLPAPER="${2:-}"; ROTATE_WALLPAPERS=0; shift 2 ;;
    --wallpaper=*)    CUSTOM_WALLPAPER="${1#*=}"; ROTATE_WALLPAPERS=0; shift ;;
    --no-boot)        INSTALL_BOOT=0; shift ;;
    --terminal-only)  INSTALL_DESKTOP=0; INSTALL_BOOT=0; shift ;;
    --no-deps)        INSTALL_DEPS=0; shift ;;
    --uninstall)      ACTION="uninstall"; shift ;;
    -h|--help)
      cat <<'EOF'
Cyber-Ops Theme — Installer for Ubuntu & Kali Linux

Usage:
  ./install.sh --alias <name> --team <purple|red|blue>
  ./install.sh --wallpaper /path/to/image.png
  ./install.sh --no-boot
  ./install.sh --terminal-only
  ./install.sh --no-deps
  ./install.sh --uninstall
EOF
      exit 0 ;;
    *) echo "Unknown option: $1 (run ./install.sh --help)"; exit 1 ;;
  esac
done

chmod +x "$REPO_DIR"/bin/* "$REPO_DIR"/scripts/*.sh 2>/dev/null || true

run_sudo() {
  if (( EUID == 0 )); then "$@"; else sudo "$@"; fi
}

uninstall_suite() {
  echo "◈ Removing Cyber-Ops Theme..."
  if [[ -f "$ZSHRC" ]]; then
    sed -i "/$MARKER_START/,/$MARKER_END/d" "$ZSHRC" 2>/dev/null || true
    sed -i "/# >>> GHOSTFACE-CYBER-HUD START >>>/,/# <<< GHOSTFACE-CYBER-HUD END <<</d" "$ZSHRC" 2>/dev/null || true
    sed -i "/# >>> GH0STF4C3-PURPLE-OPS START >>>/,/# <<< GH0STF4C3-PURPLE-OPS END <<</d" "$ZSHRC" 2>/dev/null || true
  fi
  local bak
  bak="$(ls -1t "$GHOSTTY_DIR"/config.backup.* 2>/dev/null | head -n 1 || true)"
  [[ -n "$bak" ]] && cp -f "$bak" "$GHOSTTY_DIR/config"
  [[ -f "$BACKUP_ROOT/tmux.conf.bak" ]] && cp -f "$BACKUP_ROOT/tmux.conf.bak" "$TMUX_CONF"
  if [[ -f "$BACKUP_ROOT/gtk3.css.bak" ]]; then cp -f "$BACKUP_ROOT/gtk3.css.bak" "$GTK3_DIR/gtk.css"; else rm -f "$GTK3_DIR/gtk.css"; fi
  if [[ -f "$BACKUP_ROOT/gtk4.css.bak" ]]; then cp -f "$BACKUP_ROOT/gtk4.css.bak" "$GTK4_DIR/gtk.css"; else rm -f "$GTK4_DIR/gtk.css"; fi

  "$LOCAL_BIN/cyber-evidence" stop >/dev/null 2>&1 || true
  rm -f "$AUTOSTART_DIR/cyber-ops-theme.desktop" "$LOCAL_BIN/cyber-ops-session-sync" \
        "$LOCAL_BIN/cyber-ops-next-wallpaper" "$LOCAL_BIN/cyber-evidence" "$APPS_DIR/cyber-ops-evidence.desktop"

  "$REPO_DIR/scripts/apply-gnome.sh" --restore || true
  "$REPO_DIR/scripts/apply-xfce.sh" --restore || true
  "$REPO_DIR/scripts/apply-boot.sh" --restore || true
  pkill -USR2 -x ghostty 2>/dev/null || true
  echo "✔ Rollback complete. Reboot to finish."
  exit 0
}

[[ "$ACTION" == "uninstall" ]] && uninstall_suite

OS_ID="linux"
[[ -r /etc/os-release ]] && OS_ID="$(. /etc/os-release && echo "${ID:-linux}")"
DE_NAME="${XDG_CURRENT_DESKTOP:-}"
if [[ -z "$DE_NAME" ]]; then
  if command -v xfce4-session >/dev/null 2>&1; then DE_NAME="XFCE"
  elif command -v gnome-shell >/dev/null 2>&1; then DE_NAME="GNOME"
  else DE_NAME="unknown"; fi
fi

echo "◈ Installing Cyber-Ops Theme | Alias: ${OPERATOR_ALIAS} | Team: ${OPERATOR_TEAM^^} | OS: ${OS_ID} (${DE_NAME})"

mkdir -p "$CYBER_CFG" "$BACKUP_ROOT" "$GHOSTTY_DIR/themes" "$GHOSTTY_DIR/shaders" \
         "$OMP_DIR" "$SHARE_DIR/bin" "$SHARE_DIR/scripts" "$SHARE_DIR/wallpapers" \
         "$APPS_DIR" "$LOCAL_BIN" "$AUTOSTART_DIR"
export PATH="$LOCAL_BIN:/usr/local/bin:/usr/sbin:/sbin:$PATH"

# 1. Install Dependencies
if (( INSTALL_DEPS == 1 )); then
  if command -v apt-get >/dev/null 2>&1; then
    echo "  [1/6] Updating APT cache & installing system packages..."
    run_sudo apt-get update -qq

    APT_PKGS=(zsh tmux fzf bat curl wget unzip xz-utils tar fontconfig git ca-certificates
              python3 python3-gi gir1.2-gtk-3.0 rofi plymouth plymouth-themes dbus-x11 dconf-cli libglib2.0-bin)
    [[ "$DE_NAME" == *XFCE* || "$OS_ID" == "kali" ]] && APT_PKGS+=(xfce4-genmon-plugin)
    [[ "$DE_NAME" == *GNOME* || "$OS_ID" == "ubuntu" ]] && APT_PKGS+=(gnome-shell-extensions)
    apt-cache show ghostty >/dev/null 2>&1 && APT_PKGS+=(ghostty)

    DEBIAN_FRONTEND=noninteractive run_sudo apt-get install -y -qq "${APT_PKGS[@]}" || {
      for pkg in "${APT_PKGS[@]}"; do
        DEBIAN_FRONTEND=noninteractive run_sudo apt-get install -y -qq "$pkg" 2>/dev/null || true
      done
    }
  fi

  # Fallback Ghostty installation for Ubuntu / Debian / Kali if not installed via base APT
  if ! command -v ghostty >/dev/null 2>&1; then
    echo "  [2/6] Installing Ghostty terminal..."
    ARCH_DEB="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
    CODENAME="$(. /etc/os-release 2>/dev/null && echo "${VERSION_CODENAME:-}" || true)"
    if [[ "$OS_ID" == "ubuntu" || "$OS_ID" == "kali" || "$OS_ID" == "debian" ]]; then
      DEB_URL="$(python3 - "$ARCH_DEB" "$OS_ID" "$CODENAME" <<'PY' 2>/dev/null || true
import json, sys, urllib.request
arch, os_id, codename = sys.argv[1], sys.argv[2], sys.argv[3]
req = urllib.request.Request(
    "https://api.github.com/repos/dariogriffo/ghostty-debian/releases/latest",
    headers={"User-Agent": "cyber-ops-theme"}
)
data = json.loads(urllib.request.urlopen(req, timeout=15).read().decode())
urls = [a["browser_download_url"] for a in data.get("assets", [])]
if os_id == "ubuntu":
    suites = [s for s in (codename, "resolute", "questing", "plucky", "noble") if s]
    suffixes = (f"_{arch}_ubu.deb", f"_{arch}.deb")
else:
    suites = [s for s in ("forky", "sid", "trixie", codename) if s]
    suffixes = (f"_{arch}.deb",)
for suite in suites:
    for u in urls:
        name = u.rsplit("/", 1)[-1]
        if name.startswith("ghostty_") and f".{suite}" in name and any(name.endswith(sfx) for sfx in suffixes):
            print(u); raise SystemExit(0)
PY
)"
      if [[ -n "$DEB_URL" ]]; then
        TMP_GDEB="$(mktemp /tmp/ghostty_pkg.XXXXXX.deb)"
        if curl --proto '=https' --tlsv1.2 -fsSL "$DEB_URL" -o "$TMP_GDEB"; then
          DEBIAN_FRONTEND=noninteractive run_sudo apt-get install -y -qq "$TMP_GDEB" 2>/dev/null || true
        fi
        rm -f "$TMP_GDEB"
      fi
    fi
    if ! command -v ghostty >/dev/null 2>&1 && command -v snap >/dev/null 2>&1; then
      run_sudo snap install ghostty --classic 2>/dev/null || true
    fi
    if command -v ghostty >/dev/null 2>&1; then
      echo "  [2/6] ✔ Ghostty installed ($(command -v ghostty))"
    else
      echo "  [!] Warning: Ghostty could not be installed automatically. Install it manually and re-run ./install.sh --no-deps."
    fi
  fi

  # Oh My Posh
  if ! command -v oh-my-posh >/dev/null 2>&1; then
    echo "  [3/6] Installing Oh My Posh..."
    if ! (curl --proto '=https' --tlsv1.2 -fsSL https://ohmyposh.dev/install.sh | run_sudo bash -s -- -d /usr/local/bin >/dev/null 2>&1); then
      curl --proto '=https' --tlsv1.2 -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d "$LOCAL_BIN" >/dev/null
    fi
  fi

  # JetBrainsMono Nerd Font
  if ! fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
    echo "  [4/6] Installing JetBrainsMono Nerd Font..."
    mkdir -p "$FONT_DIR"
    TMP_FONT="$(mktemp /tmp/jbmono_nf.XXXXXX.tar.xz)"
    if curl --proto '=https' --tlsv1.2 -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" -o "$TMP_FONT"; then
      tar -xJf "$TMP_FONT" -C "$FONT_DIR"
      rm -f "$TMP_FONT"
      fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
      run_sudo mkdir -p /usr/local/share/fonts/JetBrainsMonoNerdFont 2>/dev/null || true
      run_sudo cp -f "$FONT_DIR"/*.ttf /usr/local/share/fonts/JetBrainsMonoNerdFont/ 2>/dev/null || true
      run_sudo fc-cache -f /usr/local/share/fonts >/dev/null 2>&1 || true
    else
      rm -f "$TMP_FONT"
    fi
  fi
fi

# 2. Default Shell (Zsh) & Default System Terminal (Ghostty)
ZSH_BIN="$(command -v zsh || true)"
if [[ -n "$ZSH_BIN" ]]; then
  CUR_SH="$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"
  [[ "$CUR_SH" != "$ZSH_BIN" ]] && run_sudo usermod -s "$ZSH_BIN" "$TARGET_USER" 2>/dev/null || true
fi
GHOSTTY_BIN="$(command -v ghostty || true)"
if [[ -n "$GHOSTTY_BIN" ]] && command -v update-alternatives >/dev/null 2>&1; then
  run_sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator "$GHOSTTY_BIN" 90 >/dev/null 2>&1 || true
  run_sudo update-alternatives --set x-terminal-emulator "$GHOSTTY_BIN" >/dev/null 2>&1 || true
fi

# 3. Backup & Deploy Configs, Shaders, Wallpapers & Widgets
[[ -f "$GHOSTTY_DIR/config" ]] && cp -f "$GHOSTTY_DIR/config" "$GHOSTTY_DIR/config.backup.$STAMP"
[[ -f "$TMUX_CONF" && ! -f "$BACKUP_ROOT/tmux.conf.bak" ]] && cp -f "$TMUX_CONF" "$BACKUP_ROOT/tmux.conf.bak"
[[ -f "$GTK3_DIR/gtk.css" && ! -f "$BACKUP_ROOT/gtk3.css.bak" ]] && cp -f "$GTK3_DIR/gtk.css" "$BACKUP_ROOT/gtk3.css.bak"
[[ -f "$GTK4_DIR/gtk.css" && ! -f "$BACKUP_ROOT/gtk4.css.bak" ]] && cp -f "$GTK4_DIR/gtk.css" "$BACKUP_ROOT/gtk4.css.bak"

cp -f "$REPO_DIR/config/shaders/"*.glsl "$GHOSTTY_DIR/shaders/"
cp -f "$REPO_DIR/config/cyber-ops.zsh" "$OMP_DIR/cyber-ops.zsh"
cp -f "$REPO_DIR/config/cyber-ops-tools.zsh" "$OMP_DIR/cyber-ops-tools.zsh"
cp -f "$REPO_DIR/assets/wallpapers/"*.png "$SHARE_DIR/wallpapers/"
install -m 0755 "$REPO_DIR/bin/render-theme.py" "$SHARE_DIR/bin/render-theme.py"
install -m 0755 "$REPO_DIR/bin/cyber-evidence" "$LOCAL_BIN/cyber-evidence"
install -m 0755 "$REPO_DIR/scripts/next-wallpaper.sh" "$LOCAL_BIN/cyber-ops-next-wallpaper"
install -m 0755 "$REPO_DIR/scripts/apply-gnome.sh" "$SHARE_DIR/scripts/apply-gnome.sh"
install -m 0755 "$REPO_DIR/scripts/apply-xfce.sh" "$SHARE_DIR/scripts/apply-xfce.sh"
install -m 0755 "$REPO_DIR/scripts/kali-panel-hud.sh" "$SHARE_DIR/scripts/kali-panel-hud.sh"
sed "s|^Exec=.*|Exec=$LOCAL_BIN/cyber-evidence toggle|" "$REPO_DIR/config/cyber-ops-evidence.desktop" > "$APPS_DIR/cyber-ops-evidence.desktop"

PRESERVED_TGT=""
[[ -r "$CYBER_CFG/state" ]] && PRESERVED_TGT="$(awk -F= '$1=="CYBER_TARGET"{print $2; exit}' "$CYBER_CFG/state" 2>/dev/null || true)"
printf 'CYBER_ALIAS=%s\nCYBER_TEAM=%s\nCYBER_MODE=OPS\nCYBER_FX=on\nCYBER_TARGET=%s\n' \
  "$OPERATOR_ALIAS" "$OPERATOR_TEAM" "$PRESERVED_TGT" > "$CYBER_CFG/state"

# Remove any legacy state/autostart files cleanly
rm -f "$AUTOSTART_DIR/ghostface-cyber-hud.desktop" "$LOCAL_BIN/ghostface-session-sync"

python3 "$SHARE_DIR/bin/render-theme.py" --team "$OPERATOR_TEAM" --alias "$OPERATOR_ALIAS"

touch "$ZSHRC"
cp -f "$ZSHRC" "$ZSHRC.backup.$STAMP"
sed -i "/$MARKER_START/,/$MARKER_END/d" "$ZSHRC" 2>/dev/null || true
sed -i "/# >>> GHOSTFACE-CYBER-HUD START >>>/,/# <<< GHOSTFACE-CYBER-HUD END <<</d" "$ZSHRC" 2>/dev/null || true
sed -i "/# >>> GH0STF4C3-PURPLE-OPS START >>>/,/# <<< GH0STF4C3-PURPLE-OPS END <<</d" "$ZSHRC" 2>/dev/null || true

cat >> "$ZSHRC" <<EOF

$MARKER_START
export PATH="\$HOME/.local/bin:/usr/local/bin:\$PATH"
[[ -r "$OMP_DIR/cyber-ops-tools.zsh" ]] && source "$OMP_DIR/cyber-ops-tools.zsh"
[[ -r "$OMP_DIR/cyber-ops.zsh" ]] && source "$OMP_DIR/cyber-ops.zsh"
$MARKER_END
EOF
echo "  [5/6] Deployed terminal, shaders, tmux, Evidence HUD & Zsh hooks."

# 4. Desktop Profile & Automatic Wallpaper Rotation on Every Reboot
PROFILE_BOOT_IMG="$SHARE_DIR/wallpapers/${OPERATOR_TEAM}-01.png"
if [[ -n "$CUSTOM_WALLPAPER" && -f "$CUSTOM_WALLPAPER" ]]; then
  mkdir -p "$SHARE_DIR/wallpapers/custom"
  cp -f "$CUSTOM_WALLPAPER" "$SHARE_DIR/wallpapers/custom/custom.png"
  PROFILE_BOOT_IMG="$SHARE_DIR/wallpapers/custom/custom.png"
fi

if (( INSTALL_DESKTOP == 1 )); then
  cat > "$LOCAL_BIN/cyber-ops-session-sync" <<EOF
#!/usr/bin/env bash
STATE="$CYBER_CFG/state"
CYBER_TEAM="${OPERATOR_TEAM}"
[[ -r "\$STATE" ]] && CYBER_TEAM="\$(awk -F= '\$1=="CYBER_TEAM"{print \$2; exit}' "\$STATE" 2>/dev/null || echo "${OPERATOR_TEAM}")"
if [[ "\${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
  "$SHARE_DIR/scripts/apply-gnome.sh" apply "\$CYBER_TEAM" >/dev/null 2>&1 || true
elif [[ "\${XDG_CURRENT_DESKTOP:-}" == *XFCE* ]]; then
  "$SHARE_DIR/scripts/apply-xfce.sh" apply "\$CYBER_TEAM" >/dev/null 2>&1 || true
fi
if [[ "${ROTATE_WALLPAPERS}" == "1" ]]; then
  "$LOCAL_BIN/cyber-ops-next-wallpaper" >/dev/null 2>&1 || true
fi
EOF
  chmod +x "$LOCAL_BIN/cyber-ops-session-sync"

  cat > "$AUTOSTART_DIR/cyber-ops-theme.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Cyber-Ops Session Sync & Wallpaper Rotation
Exec=$LOCAL_BIN/cyber-ops-session-sync
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF

  if [[ "$DE_NAME" == *GNOME* || "$OS_ID" == "ubuntu" ]]; then
    "$SHARE_DIR/scripts/apply-gnome.sh" apply "$OPERATOR_TEAM"
  fi
  if [[ "$DE_NAME" == *XFCE* || "$OS_ID" == "kali" ]]; then
    "$SHARE_DIR/scripts/apply-xfce.sh" apply "$OPERATOR_TEAM"
  fi

  if (( ROTATE_WALLPAPERS == 1 )); then
    "$LOCAL_BIN/cyber-ops-next-wallpaper" >/dev/null 2>&1 || true
  else
    # Apply fixed custom wallpaper
    WALL_FIXED="$PROFILE_BOOT_IMG"
    if command -v gsettings >/dev/null 2>&1; then
      gsettings set org.gnome.desktop.background picture-uri "file://$WALL_FIXED" 2>/dev/null || true
      gsettings set org.gnome.desktop.background picture-uri-dark "file://$WALL_FIXED" 2>/dev/null || true
    fi
  fi
fi

# 5. Boot Screen (Plymouth image-only + GRUB + Kali LightDM)
if (( INSTALL_BOOT == 1 )) && [[ -f "$PROFILE_BOOT_IMG" ]]; then
  echo "  [6/6] Applying clean Boot & Login screen (${OPERATOR_TEAM} profile image)..."
  "$REPO_DIR/scripts/apply-boot.sh" apply "$OPERATOR_TEAM" "$PROFILE_BOOT_IMG"
fi

pkill -USR2 -x ghostty 2>/dev/null || true
echo ""
echo "✔ Installation complete (Alias: ${OPERATOR_ALIAS} | Team: ${OPERATOR_TEAM^^})."
echo "  Run 'sudo reboot' to start with the full theme."
