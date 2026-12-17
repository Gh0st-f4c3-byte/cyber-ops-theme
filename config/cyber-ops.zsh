# =============================================================================
# Cyber-Ops Theme — Zsh Engine, Custom Tool Blinking & Forensic Telemetry
# =============================================================================

export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
autoload -Uz add-zsh-hook

typeset -g _CYBER_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/cyber-ops"
typeset -g _CYBER_STATE_FILE="$_CYBER_CFG_DIR/state"
typeset -g _CYBER_BLINK_CONF="$_CYBER_CFG_DIR/blink-tools.conf"
typeset -g _CYBER_GHOSTTY_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/ghostty"
typeset -g _CYBER_SHADER_DIR="$_CYBER_GHOSTTY_DIR/shaders"
typeset -g _CYBER_OMP_THEME="${XDG_CONFIG_HOME:-$HOME/.config}/oh-my-posh/cyber-ops.omp.json"
typeset -g _CYBER_SHARE_DIR="$HOME/.local/share/cyber-ops-theme"

typeset -gx CYBER_ALIAS="${CYBER_ALIAS:-operator}"
typeset -gx CYBER_TEAM="${CYBER_TEAM:-purple}"
typeset -gx CYBER_MODE="${CYBER_MODE:-OPS}"
typeset -gx CYBER_FX="${CYBER_FX:-on}"
typeset -g  _CYBER_TARGET=""
typeset -gA _CYBER_BLINK_MAP=()
typeset -g  _CYBER_BLINK_MTIME=0
typeset -g  _CYBER_PRI="#7c3aed"

# Safe prompt printer immune to PROMPT_SUBST '$' expansion
_cyber_p() {
  setopt LOCAL_OPTIONS NO_PROMPT_SUBST
  builtin print -P -- "$@"
}

_cyber_team_color() {
  case "${CYBER_TEAM:-purple}" in
    red)  _CYBER_PRI="#ff003c" ;;
    blue) _CYBER_PRI="#00e5ff" ;;
    *)    _CYBER_PRI="#7c3aed" ;;
  esac
}

# Safe key=value parser (never executes arbitrary code from state file)
_cyber_load_state() {
  [[ -r "$_CYBER_STATE_FILE" ]] || { _cyber_team_color; return 0; }
  local key val
  while IFS='=' read -r key val; do
    case "$key" in
      CYBER_ALIAS)  export CYBER_ALIAS="$val" ;;
      CYBER_TEAM)   export CYBER_TEAM="$val" ;;
      CYBER_MODE)   export CYBER_MODE="$val" ;;
      CYBER_FX)     export CYBER_FX="$val" ;;
      CYBER_TARGET) _CYBER_TARGET="$val" ;;
    esac
  done < "$_CYBER_STATE_FILE"
  _cyber_team_color
}

_cyber_save_state() {
  command mkdir -p "$_CYBER_CFG_DIR" 2>/dev/null
  builtin printf 'CYBER_ALIAS=%s\nCYBER_TEAM=%s\nCYBER_MODE=%s\nCYBER_FX=%s\nCYBER_TARGET=%s\n' \
    "$CYBER_ALIAS" "$CYBER_TEAM" "$CYBER_MODE" "$CYBER_FX" "$_CYBER_TARGET" >| "$_CYBER_STATE_FILE"
}

_cyber_init_blink_conf() {
  [[ -f "$_CYBER_BLINK_CONF" ]] && return 0
  command mkdir -p "$_CYBER_CFG_DIR" 2>/dev/null
  cat >| "$_CYBER_BLINK_CONF" <<'EOF'
# Cyber-Ops Theme — Custom Blinking Tools (Format: binary:red|blue)
# Manage from console: theme-blinking <tool> | remove <tool> | list | import-kali
nmap:red
masscan:red
rustscan:red
msfconsole:red
msfvenom:red
sqlmap:red
dirbuster:red
dirb:red
gobuster:red
feroxbuster:red
ffuf:red
wfuzz:red
nikto:red
nuclei:red
hydra:red
hashcat:red
john:red
netexec:red
nxc:red
crackmapexec:red
responder:red
evil-winrm:red
burpsuite:red
caido:red
zaproxy:red
searchsploit:red
aircrack-ng:red
wifite:red
bettercap:red
bloodhound:red
certipy:red
kerbrute:red
chisel:red
wireshark:blue
tshark:blue
tcpdump:blue
yara:blue
volatility:blue
vol:blue
suricata:blue
zeek:blue
ghidra:blue
radare2:blue
r2:blue
gdb:blue
binwalk:blue
foremost:blue
chainsaw:blue
hayabusa:blue
EOF
}

_cyber_load_blink_map() {
  _cyber_init_blink_conf
  local mtime
  mtime="$(command stat -c '%Y' "$_CYBER_BLINK_CONF" 2>/dev/null || echo 0)"
  [[ "$mtime" == "$_CYBER_BLINK_MTIME" ]] && (( ${#_CYBER_BLINK_MAP} > 0 )) && return 0
  _CYBER_BLINK_MAP=()
  local tool pulse
  while IFS=: read -r tool pulse; do
    [[ -z "$tool" || "$tool" == \#* ]] && continue
    _CYBER_BLINK_MAP[${tool//[[:space:]]/}]=${pulse:-red}
  done < "$_CYBER_BLINK_CONF"
  _CYBER_BLINK_MTIME="$mtime"
}

_cyber_reload_ghostty() {
  command pkill -USR2 -x ghostty 2>/dev/null || true
}

_cyber_set_shader() {
  local src="$_CYBER_SHADER_DIR/$1"
  local dst="$_CYBER_SHADER_DIR/active.glsl"
  local tmp="$_CYBER_SHADER_DIR/.active.glsl.tmp.$$"
  [[ -r "$src" ]] || return 0
  if command cp -f "$src" "$tmp" 2>/dev/null && command mv -f "$tmp" "$dst" 2>/dev/null; then
    _cyber_reload_ghostty
  fi
}

_cyber_set_dnd() {
  local enable="$1"
  if (( $+commands[gsettings] )) && [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
    if [[ "$enable" == "true" ]]; then
      command gsettings set org.gnome.desktop.notifications show-banners false 2>/dev/null || true
    else
      command gsettings set org.gnome.desktop.notifications show-banners true 2>/dev/null || true
    fi
  fi
  if (( $+commands[xfconf-query] )); then
    command xfconf-query -c xfce4-notifyd -p /do-not-disturb -n -t bool -s "$enable" 2>/dev/null || true
  fi
}

_cyber_trigger_pulse() {
  local pulse_team="$1"
  local label="$2"
  [[ "$CYBER_FX" == "off" ]] && return 0

  local pulse_shader="pulse_red.glsl"
  [[ "$pulse_team" == "blue" ]] && pulse_shader="pulse_blue.glsl"

  if [[ "$CYBER_FX" == "on" ]]; then
    local ts="$(command date '+%Y-%m-%d %H:%M:%S')"
    local col="#ff003c"; local tag="OFFENSIVE"
    if [[ "$pulse_team" == "blue" ]]; then col="#00e5ff"; tag="TELEMETRY"; fi
    _cyber_p "%F{#334155}  ┌─⟦%f %F{${col}}${tag}%f %F{#334155}│%f %F{#64748b}${ts}%f %F{#334155}⟧─▶%f %F{#e2e8f0}${label}%f"
  fi

  [[ -d "$_CYBER_SHADER_DIR" ]] || return 0
  () {
    setopt LOCAL_OPTIONS NO_NOTIFY NO_MONITOR
    _cyber_set_shader "$pulse_shader"
    (
      command sleep 0.35
      local idle_src="$_CYBER_SHADER_DIR/idle.glsl"
      if [[ "$CYBER_FX" == "off" || "$CYBER_FX" == "lite" ]]; then
        idle_src="$_CYBER_SHADER_DIR/passthrough.glsl"
      fi
      local dst="$_CYBER_SHADER_DIR/active.glsl"
      local tmp="$_CYBER_SHADER_DIR/.active.glsl.restore.$$"
      if command cp -f "$idle_src" "$tmp" 2>/dev/null && command mv -f "$tmp" "$dst" 2>/dev/null; then
        command pkill -USR2 -x ghostty 2>/dev/null || true
      fi
    ) >/dev/null 2>&1 &!
  }
}

_cyber_set_opacity() {
  local val="$1"
  local cfg="$_CYBER_GHOSTTY_DIR/config"
  [[ -w "$cfg" ]] || return 0
  if command grep -qE '^[[:space:]]*background-opacity[[:space:]]*=' "$cfg" 2>/dev/null; then
    command sed -i -E "s|^[[:space:]]*background-opacity[[:space:]]*=.*|background-opacity = ${val}|" "$cfg" 2>/dev/null
  else
    print -r -- "background-opacity = ${val}" >> "$cfg"
  fi
}

_cyber_resolve_ip() {
  local iface ip_addr
  for iface in tun0 tun1 tap0 wg0 utun0; do
    if [[ -d "/sys/class/net/$iface" ]]; then
      ip_addr="$(command ip -4 -o addr show dev "$iface" 2>/dev/null | command awk '{split($4,a,"/"); print a[1]; exit}')"
      [[ -n "$ip_addr" ]] && { print -r -- "${iface}:${ip_addr}"; return 0; }
    fi
  done
  local def_line
  def_line="$(command ip -4 route get 1.1.1.1 2>/dev/null | head -n 1)"
  if [[ "$def_line" =~ 'dev ([^ ]+) src ([0-9.]+)' ]]; then
    print -r -- "${match[1]}:${match[2]}"
  fi
}

_cyber_precmd() {
  _cyber_load_state
  _cyber_load_blink_map

  if [[ -n "$_CYBER_TARGET" ]]; then
    export CYBER_TARGET="$_CYBER_TARGET"
  else
    unset CYBER_TARGET
  fi

  local net_info="$(_cyber_resolve_ip)"
  if [[ -n "$net_info" ]]; then
    export CYBER_NET="$net_info"
  else
    unset CYBER_NET
  fi
}

_cyber_preexec() {
  [[ "$CYBER_FX" == "off" ]] && return 0
  _cyber_load_blink_map

  local -a words
  words=(${(z)1})
  (( ${#words} == 0 )) && return 0

  local idx=1 tok=""
  while (( idx <= ${#words} )); do
    tok="${words[$idx]}"
    if [[ "$tok" == *=* ]] || [[ "$tok" == (sudo|doas|time|proxychains|proxychains4|torsocks|stdbuf|env|nice|nohup) ]]; then
      (( idx++ )); continue
    fi
    (( idx > 1 )) && [[ "$tok" == -* ]] && { (( idx++ )); continue; }
    break
  done
  (( idx > ${#words} )) && return 0

  local bin="${words[$idx]:t}"
  local rest="${words[$idx,-1]}"

  if [[ -n "${_CYBER_BLINK_MAP[$bin]:-}" ]]; then
    _cyber_trigger_pulse "${_CYBER_BLINK_MAP[$bin]}" "$bin"
    return 0
  fi
  if [[ "$bin" == (impacket-*|psexec.py|secretsdump.py|wmiexec.py|GetNPUsers.py|GetUserSPNs.py|exploit*) ]]; then
    _cyber_trigger_pulse "red" "$bin"
    return 0
  fi
  if [[ "$bin" == (python|python3|ruby|perl|bash|sh|zsh) && "${rest:l}" == *(exploit|payload|shellcode|reverse_shell|cve-)* ]]; then
    _cyber_trigger_pulse "red" "$bin (exploit)"
  fi
}

# =============================================================================
# Public Console Commands
# =============================================================================
theme-blinking() {
  _cyber_init_blink_conf
  local a1="${1:-}" a2="${2:-}" a3="${3:-}"

  if [[ -z "$a1" || "$a1" == "-h" || "$a1" == "--help" ]]; then
    _cyber_p "%F{${_CYBER_PRI}}◈%f %Btheme-blinking%b — Manage commands that trigger the 0.35s shader pulse"
    _cyber_p "  theme-blinking <tool> [red|blue]   Add a tool"
    _cyber_p "  theme-blinking remove <tool>       Remove a tool"
    _cyber_p "  theme-blinking list                List active tools"
    _cyber_p "  theme-blinking import-kali         Import installed Kali menu tools"
    _cyber_p "  theme-blinking clear               Clear all tools"
    return 0
  fi

  case "$a1" in
    list|ls)
      _cyber_load_blink_map
      local -a reds=() blues=()
      local k v
      for k v in "${(@kv)_CYBER_BLINK_MAP}"; do
        if [[ "$v" == "blue" ]]; then blues+=("$k"); else reds+=("$k"); fi
      done
      _cyber_p "%F{#334155}┌─⟦%f %F{${_CYBER_PRI}}◈ Blinking Arsenal%f %F{#64748b}(${#_CYBER_BLINK_MAP} tools)%f %F{#334155}⟧%f"
      _cyber_p "%F{#ff003c}  RED  (${#reds}):%f ${(j:, :)${(o)reds}}"
      _cyber_p "%F{#00e5ff}  BLUE (${#blues}):%f ${(j:, :)${(o)blues}}"
      ;;
    remove|rm|del)
      [[ -z "$a2" ]] && { _cyber_p "Usage: theme-blinking remove <tool>"; return 1; }
      local tmp="${_CYBER_BLINK_CONF}.tmp.$$"
      command awk -F: -v target="$a2" '$1 != target { print }' "$_CYBER_BLINK_CONF" >| "$tmp" && command mv -f "$tmp" "$_CYBER_BLINK_CONF"
      _CYBER_BLINK_MTIME=0; _cyber_load_blink_map
      _cyber_p "%F{#00e5a3}✔ Removed:%f %B${a2}%b"
      ;;
    clear)
      print -r -- "# Cyber-Ops Theme — Custom Blinking Tools" >| "$_CYBER_BLINK_CONF"
      _CYBER_BLINK_MTIME=0; _CYBER_BLINK_MAP=()
      _cyber_p "%F{#94a3b8}○ Blinking list cleared.%f"
      ;;
    import-kali)
      python3 - "$_CYBER_BLINK_CONF" <<'PY'
import glob, os, re, sys
conf = sys.argv[1]
existing = {}
if os.path.isfile(conf):
    for line in open(conf, encoding="utf-8"):
        if ":" in line and not line.startswith("#"):
            k, v = line.strip().split(":", 1)
            existing[k.strip()] = v.strip()
added = 0
for path in glob.glob("/usr/share/applications/kali-*.desktop"):
    txt = open(path, encoding="utf-8", errors="ignore").read()
    cats = re.search(r"^Categories=(.*)$", txt, re.M)
    ex = re.search(r"^Exec=(.*)$", txt, re.M)
    if not ex:
        continue
    bin_name = ""
    for tok in re.findall(r"[^\s\"']+", ex.group(1).strip()):
        base = os.path.basename(tok)
        if base in ("sh", "bash", "zsh", "sudo", "pkexec", "exo-open", "x-terminal-emulator", "-c", "-e") or base.startswith("-"):
            continue
        bin_name = base
        break
    if not bin_name or bin_name in existing or not re.match(r"^[a-zA-Z0-9._+-]{2,}$", bin_name):
        continue
    cat_str = cats.group(1).lower() if cats else ""
    existing[bin_name] = "blue" if any(x in cat_str for x in ("forensic", "sniffing", "defensive", "blue", "11-")) else "red"
    added += 1
with open(conf, "w", encoding="utf-8") as f:
    f.write("# Cyber-Ops Theme — Custom Blinking Tools\n")
    for k in sorted(existing):
        f.write(f"{k}:{existing[k]}\n")
print(added)
PY
      _CYBER_BLINK_MTIME=0; _cyber_load_blink_map
      _cyber_p "%F{#00e5a3}✔ Imported Kali arsenal.%f Active tools: %B${#_CYBER_BLINK_MAP}%b"
      ;;
    *)
      local tool_arg="$a1" pulse_arg="$a2"
      if [[ "$a1" == "add" ]]; then tool_arg="$a2"; pulse_arg="$a3"; fi
      local clean_tool="${tool_arg:t}"
      if [[ ! "$clean_tool" =~ '^[a-zA-Z0-9._+-]+$' ]]; then
        _cyber_p "%F{#ff003c}Invalid tool name:%f ${clean_tool}"
        return 1
      fi
      local def_pulse="red"; [[ "$CYBER_TEAM" == "blue" ]] && def_pulse="blue"
      local pulse="${pulse_arg:-$def_pulse}"
      [[ "$pulse" != (red|blue) ]] && pulse="$def_pulse"
      local tmp="${_CYBER_BLINK_CONF}.tmp.$$"
      command awk -F: -v target="$clean_tool" '$1 != target { print }' "$_CYBER_BLINK_CONF" >| "$tmp" && command mv -f "$tmp" "$_CYBER_BLINK_CONF"
      print -r -- "${clean_tool}:${pulse}" >> "$_CYBER_BLINK_CONF"
      _CYBER_BLINK_MTIME=0; _cyber_load_blink_map
      _cyber_p "%F{#00e5a3}✔ Added:%f %B${clean_tool}%b (${pulse} pulse)"
      ;;
  esac
}
alias theme-blink='theme-blinking'

set-team() {
  local new_team="${1:l}"
  if [[ "$new_team" != (purple|red|blue) ]]; then
    _cyber_p "Usage: set-team <purple|red|blue>  (Current: %B${CYBER_TEAM}%b)"
    return 1
  fi
  export CYBER_TEAM="$new_team"
  _cyber_team_color; _cyber_save_state
  if [[ -x "$_CYBER_SHARE_DIR/bin/render-theme.py" ]]; then
    python3 "$_CYBER_SHARE_DIR/bin/render-theme.py" --team "$CYBER_TEAM" --alias "$CYBER_ALIAS"
  fi
  local ut_schema="/usr/share/gnome-shell/extensions/user-theme@gnome-shell-extensions.gcampax.github.com/schemas"
  if [[ -d "$ut_schema" ]] && (( $+commands[gsettings] )); then
    command gsettings --schemadir "$ut_schema" set org.gnome.shell.extensions.user-theme name '' 2>/dev/null || true
    command gsettings --schemadir "$ut_schema" set org.gnome.shell.extensions.user-theme name 'Cyber-Ops' 2>/dev/null || true
  fi
  command cyber-ops-next-wallpaper >/dev/null 2>&1 || true
  _cyber_reload_ghostty
  command tmux source-file "$HOME/.tmux.conf" >/dev/null 2>&1 || true
  _cyber_p "%F{${_CYBER_PRI}}◈%f Team switched to %B${CYBER_TEAM:u}%b"
}

set-alias() {
  [[ -z "$1" ]] && { _cyber_p "Usage: set-alias <name>  (Current: %B${CYBER_ALIAS}%b)"; return 1; }
  export CYBER_ALIAS="$1"
  _cyber_save_state
  if [[ -x "$_CYBER_SHARE_DIR/bin/render-theme.py" ]]; then
    python3 "$_CYBER_SHARE_DIR/bin/render-theme.py" --team "$CYBER_TEAM" --alias "$CYBER_ALIAS"
  fi
  _cyber_p "%F{#00e5a3}✔ Alias updated:%f %B${CYBER_ALIAS}%b"
}

set-target() {
  [[ -z "$1" ]] && { _cyber_p "Usage: set-target <ip-or-domain>"; return 1; }
  _CYBER_TARGET="$1"
  _cyber_save_state; _cyber_precmd
  _cyber_p "%F{${_CYBER_PRI}}◎ Target locked:%f %B${CYBER_TARGET}%b"
}

clear-target() {
  _CYBER_TARGET=""
  _cyber_save_state; _cyber_precmd
  _cyber_p "%F{#94a3b8}◎ Target cleared.%f"
}

cyber-mode() {
  case "${1:-status}" in
    course|present|on)
      export CYBER_MODE="COURSE"; _cyber_save_state
      _cyber_set_opacity "0.94"; _cyber_set_dnd "true"; _cyber_reload_ghostty
      _cyber_p "%F{${_CYBER_PRI}}◈%f Course mode active (contrast 0.94, Do-Not-Disturb enabled)" ;;
    ops|normal|off)
      export CYBER_MODE="OPS"; _cyber_save_state
      _cyber_set_opacity "0.86"; _cyber_set_dnd "false"; _cyber_reload_ghostty
      _cyber_p "%F{${_CYBER_PRI}}◈%f Standard Ops mode restored (opacity 0.86)" ;;
    *)
      _cyber_p "%F{${_CYBER_PRI}}◈%f Alias=%B${CYBER_ALIAS}%b │ Team=%B${CYBER_TEAM:u}%b │ Mode=${CYBER_MODE} │ FX=${CYBER_FX} │ Target=${CYBER_TARGET:-none}" ;;
  esac
}

cyber-fx() {
  case "${1:-status}" in
    on)     export CYBER_FX="on"; _cyber_save_state; _cyber_set_shader "idle.glsl"; _cyber_p "%F{${_CYBER_PRI}}⚡%f Shader FX: %BON%b (cursor glow trail + tool pulse)" ;;
    subtle) export CYBER_FX="subtle"; _cyber_save_state; _cyber_set_shader "idle.glsl"; _cyber_p "%F{${_CYBER_PRI}}◈%f Shader FX: %BSUBTLE%b (cursor glow trail + pulse, no banner)" ;;
    lite)   export CYBER_FX="lite"; _cyber_save_state; _cyber_set_shader "passthrough.glsl"; _cyber_p "%F{#94a3b8}○%f Shader FX: %BLITE%b (low-RAM VM mode: pulse only, no idle trail)" ;;
    off)    export CYBER_FX="off"; _cyber_save_state; _cyber_set_shader "passthrough.glsl"; _cyber_p "○ Shader FX: %BOFF%b" ;;
    test)   local prev="$CYBER_FX"; export CYBER_FX="on"; _cyber_trigger_pulse "${2:-$CYBER_TEAM}" "demo-tool"; export CYBER_FX="$prev" ;;
    *)      _cyber_p "Usage: cyber-fx [on|subtle|lite|off|test red|test blue]" ;;
  esac
}

evidence-stamp() {
  _cyber_precmd
  local note="${*:-EVIDENCE}"
  local ts="$(command date '+%Y-%m-%d %H:%M:%S %Z')"
  _cyber_p "%F{#334155}╔══⟦%f %F{${_CYBER_PRI}}◈ ${CYBER_ALIAS} // ${CYBER_TEAM:u} EVIDENCE%f %F{#334155}⟧══════════════════════════════════%f"
  _cyber_p "%F{#334155}║%f %F{#94a3b8}TIMESTAMP :%f %B%F{#e2e8f0}${ts}%f%b"
  _cyber_p "%F{#334155}║%f %F{#94a3b8}SOURCE    :%f %F{#e2e8f0}${CYBER_NET:-local}%f   %F{#334155}──▶%f   %F{#94a3b8}TARGET :%f %F{${_CYBER_PRI}}${CYBER_TARGET:-unset}%f"
  _cyber_p "%F{#334155}║%f %F{#94a3b8}CONTEXT   :%f %F{#e2e8f0}${note}%f"
  _cyber_p "%F{#334155}╚══════════════════════════════════════════════════════════════════════════%f"
}

_cyber_welcome() {
  [[ -o interactive ]] || return 0
  [[ "${CYBER_NO_BANNER:-0}" == "1" ]] && return 0
  _cyber_p "%F{#334155}╭─⟦%f %F{${_CYBER_PRI}}◈%f %B%F{#e2e8f0}${CYBER_ALIAS}%f%b %F{#334155}//%f %F{${_CYBER_PRI}}${CYBER_TEAM:u}%f %F{#334155}⟧─⟦%f %F{#64748b}theme-blinking │ cyber-evidence │ set-team │ set-target%f %F{#334155}⟧%f"
}

add-zsh-hook -D preexec _cyber_preexec 2>/dev/null
add-zsh-hook -D precmd _cyber_precmd 2>/dev/null
add-zsh-hook preexec _cyber_preexec
add-zsh-hook precmd _cyber_precmd

_cyber_load_state
_cyber_precmd

if (( $+commands[oh-my-posh] )) && [[ -r "$_CYBER_OMP_THEME" ]]; then
  eval "$(oh-my-posh init zsh --config "$_CYBER_OMP_THEME")"
fi

_cyber_welcome
