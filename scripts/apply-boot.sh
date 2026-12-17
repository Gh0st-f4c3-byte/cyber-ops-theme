#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Clean Boot Splash (Plymouth), GRUB & Kali LightDM Greeter
# Displays ONLY the clean profile image (zero loading box / zero overlay).
# =============================================================================
set -euo pipefail

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"

MODE="${1:-apply}"
TEAM="${2:-purple}"
PROFILE_PNG="${3:-}"

SYS_BG_DIR="/usr/share/backgrounds/cyber-ops"
PLYMOUTH_DIR="/usr/share/plymouth/themes/cyber-ops"
LIGHTDM_CONF="/etc/lightdm/lightdm-gtk-greeter.conf"
GRUB_DEFAULT="/etc/default/grub"

run_sudo() {
  if (( EUID == 0 )); then "$@"; else sudo "$@"; fi
}

case "$TEAM" in
  red)  GREETER_ICONS="Flat-Remix-Red-Dark" ;;
  *)    GREETER_ICONS="Flat-Remix-Blue-Dark" ;;
esac

if [[ "$MODE" == "--restore" ]]; then
  [[ -f "${LIGHTDM_CONF}.cyber-ops.bak" ]] && run_sudo cp -f "${LIGHTDM_CONF}.cyber-ops.bak" "$LIGHTDM_CONF"
  if [[ -f "${GRUB_DEFAULT}.cyber-ops.bak" ]]; then
    run_sudo cp -f "${GRUB_DEFAULT}.cyber-ops.bak" "$GRUB_DEFAULT"
    run_sudo rm -f /boot/grub/cyber-ops-bg.png
    command -v update-grub >/dev/null 2>&1 && run_sudo update-grub >/dev/null 2>&1 || true
  fi
  if [[ -f "/usr/share/plymouth/cyber-ops-prev-theme.txt" ]]; then
    PREV_PLY="$(cat /usr/share/plymouth/cyber-ops-prev-theme.txt || true)"
    [[ -n "$PREV_PLY" ]] && command -v plymouth-set-default-theme >/dev/null 2>&1 && \
      run_sudo plymouth-set-default-theme -R "$PREV_PLY" >/dev/null 2>&1 || true
  fi
  exit 0
fi

[[ -n "$PROFILE_PNG" && -f "$PROFILE_PNG" ]] || exit 0

run_sudo mkdir -p "$SYS_BG_DIR"
run_sudo install -m 0644 "$PROFILE_PNG" "$SYS_BG_DIR/cyber-ops-profile.png"

# 1. Kali LightDM Login Screen (clean dark theme + profile image; never touches Ubuntu GDM)
if [[ -f "$LIGHTDM_CONF" ]]; then
  [[ -f "${LIGHTDM_CONF}.cyber-ops.bak" ]] || run_sudo cp -f "$LIGHTDM_CONF" "${LIGHTDM_CONF}.cyber-ops.bak"
  [[ -d "/usr/share/icons/$GREETER_ICONS" ]] || GREETER_ICONS="Flat-Remix-Blue-Dark"
  TMP_LDM="$(mktemp /tmp/lightdm_cyber.XXXXXX)"
  cat > "$TMP_LDM" <<EOF
[greeter]
background = $SYS_BG_DIR/cyber-ops-profile.png
theme-name = Kali-Dark
font-name = JetBrainsMono Nerd Font 10
icon-theme-name = $GREETER_ICONS
xft-antialias = true
xft-dpi = 96
xft-hintstyle = slight
xft-rgba = rgb
indicators = ~host;~spacer;~session;~layout;~a11y;~clock;~power;
clock-format = %Y-%m-%d %H:%M:%S
screensaver-timeout = 60
user-background = false
EOF
  run_sudo install -m 0644 "$TMP_LDM" "$LIGHTDM_CONF"
  rm -f "$TMP_LDM"
  echo "  ✔ Configured LightDM Login Screen (Kali-Dark + ${TEAM} profile image)."
fi

# 2. GRUB Bootloader Background
if [[ -f "$GRUB_DEFAULT" && -d "/boot/grub" ]]; then
  [[ -f "${GRUB_DEFAULT}.cyber-ops.bak" ]] || run_sudo cp -f "$GRUB_DEFAULT" "${GRUB_DEFAULT}.cyber-ops.bak"
  run_sudo install -m 0644 "$PROFILE_PNG" /boot/grub/cyber-ops-bg.png
  if grep -qE '^[#[:space:]]*GRUB_BACKGROUND=' "$GRUB_DEFAULT"; then
    run_sudo sed -i -E 's|^[#[:space:]]*GRUB_BACKGROUND=.*|GRUB_BACKGROUND="/boot/grub/cyber-ops-bg.png"|' "$GRUB_DEFAULT"
  else
    echo 'GRUB_BACKGROUND="/boot/grub/cyber-ops-bg.png"' | run_sudo tee -a "$GRUB_DEFAULT" >/dev/null
  fi
  command -v update-grub >/dev/null 2>&1 && run_sudo update-grub >/dev/null 2>&1 || true
  echo "  ✔ Configured GRUB Bootloader (${TEAM} profile image)."
fi

# 3. Plymouth Clean Fullscreen Boot Image (NO loading box or center overlay)
if command -v plymouth >/dev/null 2>&1; then
  if command -v plymouth-set-default-theme >/dev/null 2>&1 && [[ ! -f "/usr/share/plymouth/cyber-ops-prev-theme.txt" ]]; then
    plymouth-set-default-theme 2>/dev/null | run_sudo tee /usr/share/plymouth/cyber-ops-prev-theme.txt >/dev/null || true
  fi
  run_sudo mkdir -p "$PLYMOUTH_DIR"
  run_sudo rm -f "$PLYMOUTH_DIR/logo.png"
  run_sudo install -m 0644 "$PROFILE_PNG" "$PLYMOUTH_DIR/background.png"

  TMP_PLY="$(mktemp /tmp/cyber_ply.XXXXXX)"
  cat > "$TMP_PLY" <<'EOF'
[Plymouth Theme]
Name=Cyber-Ops
Description=Minimalist Cyber-Ops Boot Screen
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/cyber-ops
ScriptFile=/usr/share/plymouth/themes/cyber-ops/cyber-ops.script
EOF
  run_sudo install -m 0644 "$TMP_PLY" "$PLYMOUTH_DIR/cyber-ops.plymouth"
  rm -f "$TMP_PLY"

  TMP_SCR="$(mktemp /tmp/cyber_scr.XXXXXX)"
  cat > "$TMP_SCR" <<'EOF'
Window.SetBackgroundTopColor(0.020, 0.022, 0.028);
Window.SetBackgroundBottomColor(0.020, 0.022, 0.028);

sw = Window.GetWidth();
sh = Window.GetHeight();
bg_img = Image("background.png").Scale(sw, sh);
bg_sprite = Sprite(bg_img);
bg_sprite.SetX(0);
bg_sprite.SetY(0);
bg_sprite.SetZ(-100);
EOF
  run_sudo install -m 0644 "$TMP_SCR" "$PLYMOUTH_DIR/cyber-ops.script"
  rm -f "$TMP_SCR"

  if command -v plymouth-set-default-theme >/dev/null 2>&1; then
    run_sudo plymouth-set-default-theme -R cyber-ops >/dev/null 2>&1 || true
  elif command -v update-alternatives >/dev/null 2>&1; then
    run_sudo update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth \
      "$PLYMOUTH_DIR/cyber-ops.plymouth" 200 >/dev/null 2>&1 || true
    run_sudo update-alternatives --set default.plymouth "$PLYMOUTH_DIR/cyber-ops.plymouth" >/dev/null 2>&1 || true
    command -v update-initramfs >/dev/null 2>&1 && run_sudo update-initramfs -u >/dev/null 2>&1 || true
  fi
  echo "  ✔ Configured clean Plymouth Boot Screen (image-only, zero loading box)."
fi
