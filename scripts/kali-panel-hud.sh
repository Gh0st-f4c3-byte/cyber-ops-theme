#!/usr/bin/env bash
# =============================================================================
# Cyber-Ops Theme — Kali XFCE Top-Bar Telemetry Widget (xfce4-genmon-plugin)
# =============================================================================
STATE_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/cyber-ops/state"
CYBER_ALIAS="operator"
CYBER_TEAM="purple"
CYBER_TARGET=""

if [[ -r "$STATE_FILE" ]]; then
  while IFS='=' read -r k v; do
    case "$k" in
      CYBER_ALIAS)  [[ -n "$v" ]] && CYBER_ALIAS="$v" ;;
      CYBER_TEAM)   [[ -n "$v" ]] && CYBER_TEAM="$v" ;;
      CYBER_TARGET) CYBER_TARGET="$v" ;;
    esac
  done < "$STATE_FILE"
fi

case "$CYBER_TEAM" in
  red)  NEON="#ff003c" ;;
  blue) NEON="#00e5ff" ;;
  *)    NEON="#7c3aed" ;;
esac

resolve_ip() {
  local iface ip_addr
  for iface in tun0 tun1 tap0 wg0; do
    if [[ -d "/sys/class/net/$iface" ]]; then
      ip_addr="$(ip -4 -o addr show dev "$iface" 2>/dev/null | awk '{split($4,a,"/"); print a[1]; exit}')"
      [[ -n "$ip_addr" ]] && { echo "${iface}:${ip_addr}"; return 0; }
    fi
  done
  local def_line
  def_line="$(ip -4 route get 1.1.1.1 2>/dev/null | head -n 1 || true)"
  if [[ "$def_line" =~ dev[[:space:]]([^[:space:]]+)[[:space:]]src[[:space:]]([0-9.]+) ]]; then
    echo "${BASH_REMATCH[1]}:${BASH_REMATCH[2]}"
    return 0
  fi
  echo "offline"
}

esc() { local s="$1"; s="${s//&/&amp;}"; s="${s//</&lt;}"; s="${s//>/&gt;}"; echo "$s"; }

NET="$(esc "$(resolve_ip)")"
NOW="$(date '+%Y-%m-%d %H:%M:%S')"
ALIAS_XML="$(esc "$CYBER_ALIAS")"
TGT_SEG=""
[[ -n "$CYBER_TARGET" ]] && TGT_SEG=" <span foreground='#334155'>│</span> <span foreground='${NEON}' weight='bold'>◎ $(esc "$CYBER_TARGET")</span>"

cat <<EOF
<txt><span foreground='#334155'>⟦</span> <span foreground='${NEON}' weight='bold'>◈</span> <span foreground='#e2e8f0' weight='bold'>${ALIAS_XML}</span> <span foreground='#334155'>│</span> <span foreground='#94a3b8'>⛨ ${NET}</span>${TGT_SEG} <span foreground='#334155'>│</span> <span foreground='#e2e8f0'>${NOW}</span> <span foreground='#334155'>⟧</span></txt>
<tool>Cyber-Ops Telemetry (${CYBER_TEAM^^})
Alias  : ${CYBER_ALIAS}
Source : ${NET}
Target : ${CYBER_TARGET:-unset}
Click  : Toggle Web Evidence Widget</tool>
<click>$HOME/.local/bin/cyber-evidence toggle</click>
EOF
