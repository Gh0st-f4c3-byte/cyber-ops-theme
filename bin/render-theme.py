#!/usr/bin/env python3
"""
Cyber-Ops Theme — Minimalist 90/8/2 Multi-Team Config Renderer.
Renders Ghostty, Oh My Posh, Tmux, GTK3/GTK4 Explorer lines, Firefox userChrome.css,
and Rofi HUD switcher from a single clean team definition (purple | red | blue).
"""
import argparse
import configparser
import json
import os
import shutil
import subprocess
from pathlib import Path

TEAMS = {
    "purple": {
        "badge": "PURPLE", "bg": "#07080d", "surface": "#0b0d15", "card": "#10131f",
        "sel": "#1e1638", "primary": "#7c3aed", "primary_rgb": "124, 58, 237",
        "primary_glsl": "vec3(0.486, 0.227, 0.929)", "secondary_glsl": "vec3(0.000, 0.898, 1.000)",
        "alert": "#ff003c", "frame": "#334155",
    },
    "red": {
        "badge": "RED", "bg": "#080608", "surface": "#0f0a0c", "card": "#170e12",
        "sel": "#330a15", "primary": "#ff003c", "primary_rgb": "255, 0, 60",
        "primary_glsl": "vec3(1.000, 0.000, 0.235)", "secondary_glsl": "vec3(1.000, 0.450, 0.200)",
        "alert": "#ffb000", "frame": "#382830",
    },
    "blue": {
        "badge": "BLUE", "bg": "#05080f", "surface": "#090f1a", "card": "#0d1626",
        "sel": "#0c2542", "primary": "#00e5ff", "primary_rgb": "0, 229, 255",
        "primary_glsl": "vec3(0.000, 0.898, 1.000)", "secondary_glsl": "vec3(0.145, 0.388, 0.922)",
        "alert": "#ff003c", "frame": "#2b3b4e",
    },
}


def is_vm() -> bool:
    if shutil.which("systemd-detect-virt"):
        if subprocess.call(["systemd-detect-virt", "--vm", "--quiet"],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) == 0:
            return True
    try:
        dmi = Path("/sys/class/dmi/id/product_name").read_text(errors="ignore").lower()
        return any(k in dmi for k in ("vmware", "virtualbox", "kvm", "qemu", "virtual machine"))
    except OSError:
        return False


def write_ghostty(xdg_cfg: Path, t: dict, vm_mode: bool):
    themes_dir = xdg_cfg / "ghostty" / "themes"
    shaders_dir = xdg_cfg / "ghostty" / "shaders"
    themes_dir.mkdir(parents=True, exist_ok=True)
    shaders_dir.mkdir(parents=True, exist_ok=True)

    (themes_dir / "cyber-ops").write_text(f"""# Cyber-Ops Theme — Ghostty Palette ({t['badge']})
background = {t['bg']}
foreground = #e2e8f0
cursor-color = {t['primary']}
cursor-text = {t['bg']}
selection-background = {t['sel']}
selection-foreground = #ffffff

palette = 0=#0c0f17
palette = 1=#ff003c
palette = 2=#00e5a3
palette = 3=#f59e0b
palette = 4=#2563eb
palette = 5=#7c3aed
palette = 6=#00e5ff
palette = 7=#cbd5e1
palette = 8=#475569
palette = 9=#ff335c
palette = 10=#34f5c5
palette = 11=#fbbf24
palette = 12=#38bdf8
palette = 13=#8b5cf6
palette = 14=#67e8f9
palette = 15=#f8fafc
""", encoding="utf-8")

    (shaders_dir / "idle.glsl").write_text(f"""// Cyber-Ops Theme — Glowing Neon Cursor Trail ({t['badge']})
float segProj(vec2 p, vec2 a, vec2 b, out float h) {{
    vec2 pa = p - a, ba = b - a;
    h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
    return length(pa - ba * h);
}}
void mainImage(out vec4 fragColor, in vec2 fragCoord) {{
    vec2 uv = fragCoord / iResolution.xy;
    vec4 base = texture(iChannel0, uv);
    vec3 col = base.rgb;
    float alpha = base.a;
    float t = clamp((iTime - iTimeCursorChange) / 0.18, 0.0, 1.0);
    if (t < 1.0) {{
        vec2 cur = vec2(iCurrentCursor.x + iCurrentCursor.z * 0.5, iCurrentCursor.y - iCurrentCursor.w * 0.5);
        vec2 prv = vec2(iPreviousCursor.x + iPreviousCursor.z * 0.5, iPreviousCursor.y - iPreviousCursor.w * 0.5);
        if (length(cur - prv) > 2.0) {{
            float inv = 1.0 - t;
            vec2 tail = mix(prv, cur, 1.0 - inv * inv * inv);
            float h = 0.0;
            float d = segProj(fragCoord, tail, cur, h);
            float baseRad = max(iCurrentCursor.z * 0.55, iCurrentCursor.w * 0.34);
            float rad = mix(baseRad * 0.22, baseRad, h);
            float fade = 1.0 - t;
            float core = smoothstep(rad, 0.0, d) * fade;
            float halo = smoothstep(rad * 2.5, 0.0, d) * fade * 0.48;
            float intensity = clamp(core * 0.78 + halo, 0.0, 0.90);
            vec3 trailCol = mix({t['secondary_glsl']}, {t['primary_glsl']}, smoothstep(0.0, 0.80, h));
            col = mix(col, trailCol, intensity);
            alpha = max(alpha, intensity * 0.85);
        }}
    }}
    fragColor = vec4(col, alpha);
}}
""", encoding="utf-8")

    # Enable the glowing neon cursor trail by default everywhere (blur disabled on VMs for speed)
    shutil.copyfile(shaders_dir / "idle.glsl", shaders_dir / "active.glsl")

    (xdg_cfg / "ghostty" / "config").write_text(f"""# Cyber-Ops Theme — Ghostty Configuration ({'VM Optimized' if vm_mode else 'GPU Mode'})
theme = cyber-ops
background-opacity = 0.86
background-blur = {'0' if vm_mode else '20'}
font-family = JetBrainsMono Nerd Font
font-size = 12.5
bold-is-bright = true
cursor-style = block
cursor-style-blink = true
window-padding-x = 14
window-padding-y = 10
window-padding-balance = true
window-decoration = true
confirm-close-surface = false
custom-shader = {shaders_dir}/active.glsl
custom-shader-animation = true
""", encoding="utf-8")


def write_omp(xdg_cfg: Path, t: dict):
    omp_dir = xdg_cfg / "oh-my-posh"
    omp_dir.mkdir(parents=True, exist_ok=True)
    omp = {
        "$schema": "https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/schema.json",
        "version": 2,
        "final_space": True,
        "console_title_template": "{{ if .Env.CYBER_ALIAS }}{{ .Env.CYBER_ALIAS }}{{ else }}operator{{ end }} // {{ .Folder }}",
        "palette": {
            "bg": t["bg"], "frame": t["frame"], "neon": t["primary"],
            "amber": "#f59e0b", "alert": t["alert"],
            "text": "#e2e8f0", "slate": "#94a3b8", "muted": "#64748b",
        },
        "transient_prompt": {
            "background": "transparent",
            "foreground": "p:slate",
            "template": "<p:neon>◈</> <p:muted>{{ now | date \"2006-01-02 15:04:05\" }}</>{{ if .Env.CYBER_NET }} <p:frame>│</> <p:slate>{{ .Env.CYBER_NET }}</>{{ end }}{{ if .Env.CYBER_TARGET }} <p:frame>→</> <p:neon>◎ {{ .Env.CYBER_TARGET }}</>{{ end }} {{ if gt .Code 0 }}<p:alert>✖ ❯</>{{ else }}<p:neon>❯</>{{ end }} ",
        },
        "secondary_prompt": {
            "background": "transparent",
            "foreground": "p:neon",
            "template": "<p:frame>├─</> <p:neon>»</> ",
        },
        "blocks": [
            {
                "type": "prompt", "alignment": "left", "newline": True,
                "segments": [
                    {
                        "type": "text", "style": "plain", "foreground": "p:text",
                        "template": "<p:frame>┌─⟦</> {{ if .Root }}<p:alert>⚡ {{ if .Env.CYBER_ALIAS }}{{ .Env.CYBER_ALIAS }}{{ else }}operator{{ end }} // ROOT</>{{ else }}<p:neon>◈</> <p:text>{{ if .Env.CYBER_ALIAS }}{{ .Env.CYBER_ALIAS }}{{ else }}operator{{ end }}</>{{ end }}{{ if eq .Env.CYBER_MODE \"COURSE\" }} <p:neon>● REC</>{{ end }} <p:frame>⟧</>",
                    },
                    {
                        "type": "path", "style": "plain", "foreground": "p:slate",
                        "properties": {"style": "agnoster_short", "max_depth": 3, "folder_icon": "..", "home_icon": "~"},
                        "template": "<p:frame>─⟦</> <p:text>{{ .Path }}</> <p:frame>⟧</>",
                    },
                    {
                        "type": "git", "style": "plain", "foreground": "p:slate",
                        "properties": {"branch_icon": "\ue725 ", "fetch_status": True, "fetch_upstream_icon": False},
                        "template": "<p:frame>─⟦</> <p:neon>{{ .HEAD }}</>{{ if .Working.Changed }} <p:alert>✱</>{{ end }} <p:frame>⟧</>",
                    },
                    {
                        "type": "python", "style": "plain", "foreground": "p:slate",
                        "properties": {"display_mode": "environment", "fetch_virtual_env": True, "fetch_version": False},
                        "template": "{{ if .Venv }}<p:frame>─⟦</> py:{{ .Venv }} <p:frame>⟧</>{{ end }}",
                    },
                ],
            },
            {
                "type": "prompt", "alignment": "right",
                "segments": [
                    {
                        "type": "text", "style": "plain", "foreground": "p:neon",
                        "template": "{{ if .Env.CYBER_TARGET }}<p:frame>⟦</> <p:neon>◎ {{ .Env.CYBER_TARGET }}</> <p:frame>⟧</> {{ end }}",
                    },
                    {
                        "type": "text", "style": "plain", "foreground": "p:slate",
                        "template": "{{ if .Env.CYBER_NET }}<p:frame>⟦</> <p:neon>⛨</> <p:slate>{{ .Env.CYBER_NET }}</> <p:frame>⟧</> {{ end }}",
                    },
                    {
                        "type": "executiontime", "style": "plain", "foreground": "p:slate",
                        "foreground_templates": [
                            "{{ if ge .Ms 1000 }}p:amber{{ end }}"
                        ],
                        "properties": {"threshold": 0, "style": "austin", "always_enabled": True},
                        "template": "<p:frame>⟦</> {{ if ge .Ms 1000 }}<p:amber>⏱ {{ .FormattedMs }}</>{{ else }}<p:neon>⏱</> <p:slate>{{ .FormattedMs }}</>{{ end }} <p:frame>⟧</> ",
                    },
                    {
                        "type": "status", "style": "plain", "foreground": "p:muted",
                        "properties": {"always_enabled": True},
                        "template": "{{ if gt .Code 0 }}<p:frame>⟦</> <p:alert>✖ {{ .Code }}</> <p:frame>│</> <p:muted>{{ now | date \"2006-01-02 15:04:05\" }}</> <p:frame>⟧</>{{ else }}<p:frame>⟦</> <p:muted>{{ now | date \"2006-01-02 15:04:05\" }}</> <p:frame>⟧</>{{ end }}",
                    },
                ],
            },
            {
                "type": "prompt", "alignment": "left", "newline": True,
                "segments": [{
                    "type": "text", "style": "plain", "foreground": "p:neon",
                    "foreground_templates": ["{{ if gt .Code 0 }}p:alert{{ end }}"],
                    "template": "<p:frame>└─</>▶ ",
                }],
            },
        ],
    }
    (omp_dir / "cyber-ops.omp.json").write_text(json.dumps(omp, indent=2), encoding="utf-8")


def write_gtk(xdg_cfg: Path, t: dict):
    for d in ("gtk-3.0", "gtk-4.0"):
        (xdg_cfg / d).mkdir(parents=True, exist_ok=True)

    (xdg_cfg / "gtk-4.0" / "gtk.css").write_text(f"""/* Cyber-Ops Theme — GTK4 & Nautilus Hairlines ({t['badge']}) */
@define-color accent_bg_color {t['primary']};
@define-color accent_fg_color {t['bg']};
@define-color accent_color {t['primary']};
@define-color window_bg_color {t['bg']};
@define-color window_fg_color #e2e8f0;
@define-color view_bg_color #090b12;
@define-color view_fg_color #e2e8f0;
@define-color headerbar_bg_color {t['surface']};
@define-color headerbar_fg_color #e2e8f0;
@define-color card_bg_color {t['card']};
@define-color popover_bg_color {t['surface']};
@define-color sidebar_bg_color {t['bg']};

window.csd, window {{ border: 1px solid rgba({t['primary_rgb']}, 0.65); }}
window.csd:backdrop, window:backdrop {{ border: 1px solid rgba(51, 65, 85, 0.40); }}
headerbar {{ border-bottom: 1px solid rgba({t['primary_rgb']}, 0.38); }}
.navigation-sidebar {{ border-right: 1px solid rgba({t['primary_rgb']}, 0.45); background-color: {t['bg']}; }}
.navigation-sidebar row:selected {{ background-color: rgba({t['primary_rgb']}, 0.16); box-shadow: inset 2px 0 0 {t['primary']}; }}
columnview listview row, listview row {{ border-bottom: 1px solid rgba(51, 65, 85, 0.30); }}
""", encoding="utf-8")

    (xdg_cfg / "gtk-3.0" / "gtk.css").write_text(f"""/* Cyber-Ops Theme — GTK3, Thunar Explorer & XFCE Panels ({t['badge']}) */
@define-color theme_bg_color {t['bg']};
@define-color theme_fg_color #e2e8f0;
@define-color theme_base_color #090b12;
@define-color theme_text_color #e2e8f0;
@define-color theme_selected_bg_color {t['sel']};
@define-color theme_selected_fg_color #ffffff;

decoration {{ border: 1px solid rgba({t['primary_rgb']}, 0.72); }}
decoration:backdrop {{ border: 1px solid rgba(51, 65, 85, 0.40); }}
headerbar, .titlebar, menubar {{ background-image: none; background-color: {t['surface']}; color: #e2e8f0; border-bottom: 1px solid rgba({t['primary_rgb']}, 0.40); }}

window.thunar paned > separator, paned > separator {{ background-color: rgba({t['primary_rgb']}, 0.50); min-width: 1px; }}
window.thunar .sidebar, .sidebar {{ background-color: {t['bg']}; border-right: 1px solid rgba({t['primary_rgb']}, 0.45); }}
window.thunar .sidebar treeview.view:selected, treeview.view:selected {{ background-color: {t['sel']}; color: #ffffff; border-left: 2px solid {t['primary']}; }}
window.thunar toolbar, toolbar {{ background-color: {t['surface']}; border-bottom: 1px solid rgba({t['primary_rgb']}, 0.35); }}
window.thunar statusbar, statusbar {{ background-color: {t['bg']}; border-top: 1px solid rgba({t['primary_rgb']}, 0.35); color: #94a3b8; }}

#XfcePanelWindow.panel-1 {{ background-color: rgba(7, 8, 13, 0.94); color: #e2e8f0; border-bottom: 1px solid rgba({t['primary_rgb']}, 0.55); }}
#XfcePanelWindow.panel-2 {{ background-color: rgba(7, 8, 13, 0.90); border: 1px solid rgba({t['primary_rgb']}, 0.60); border-left: 3px solid {t['primary']}; border-radius: 10px; }}
#XfcePanelWindow.panel-2 button {{ border-radius: 7px; padding: 4px; margin: 2px 3px; }}
#XfcePanelWindow.panel-2 button:hover {{ background-color: rgba({t['primary_rgb']}, 0.22); }}
#XfceNotifyWindow {{ background-color: {t['surface']}; color: #e2e8f0; border: 1px solid {t['primary']}; border-radius: 5px; }}
""", encoding="utf-8")


def write_firefox(home: Path, t: dict):
    css = f"""/* Cyber-Ops Theme — Firefox Minimalist Hairlines ({t['badge']}) */
#navigator-toolbox {{ background-color: {t['bg']} !important; border-bottom: 1px solid rgba({t['primary_rgb']}, 0.55) !important; }}
#TabsToolbar, #nav-bar, #PersonalToolbar {{ background-color: {t['surface']} !important; color: #e2e8f0 !important; }}
.tab-background[selected="true"] {{ background-color: {t['card']} !important; border-top: 2px solid {t['primary']} !important; }}
#urlbar-background {{ background-color: {t['bg']} !important; border: 1px solid #1e293b !important; }}
#urlbar[focused="true"] > #urlbar-background {{ border: 1px solid {t['primary']} !important; }}
"""
    for root in (home / ".mozilla" / "firefox", home / "snap" / "firefox" / "common" / ".mozilla" / "firefox"):
        ini = root / "profiles.ini"
        if not ini.is_file():
            continue
        cp = configparser.ConfigParser()
        try:
            cp.read(ini, encoding="utf-8")
        except Exception:
            continue
        for sec in cp.sections():
            if not cp.has_option(sec, "Path"):
                continue
            pdir = (root / cp.get(sec, "Path")) if cp.getboolean(sec, "IsRelative", fallback=True) else Path(cp.get(sec, "Path"))
            if not pdir.is_dir():
                continue
            (pdir / "chrome").mkdir(parents=True, exist_ok=True)
            (pdir / "chrome" / "userChrome.css").write_text(css, encoding="utf-8")
            ujs = pdir / "user.js"
            pref = 'user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
            cur = ujs.read_text(encoding="utf-8", errors="ignore") if ujs.is_file() else ""
            if "toolkit.legacyUserProfileCustomizations.stylesheets" not in cur:
                ujs.write_text((cur.rstrip() + "\n" + pref + "\n").lstrip(), encoding="utf-8")


def write_rofi(xdg_cfg: Path, t: dict, alias_name: str):
    (xdg_cfg / "rofi").mkdir(parents=True, exist_ok=True)
    safe = alias_name.replace('"', "'")
    (xdg_cfg / "rofi" / "cyber-ops.rasi").write_text(f"""configuration {{
    modi: "window,drun";
    show-icons: true;
    window-format: "{{c}}  ──  {{t}}";
    display-window: "◈ {safe}";
    display-drun: "◈ {safe}";
}}
* {{
    bg: {t['bg']}F0; surface: {t['surface']}; primary: {t['primary']};
    fg: #e2e8f0; muted: #64748b; background-color: transparent; text-color: @fg;
    font: "JetBrainsMono Nerd Font 10.5";
}}
window {{ width: 600px; background-color: @bg; border: 1px; border-color: @primary; border-radius: 8px; padding: 14px; }}
mainbox {{ spacing: 10px; }}
inputbar {{ background-color: @surface; border: 1px; border-color: #1e293b; border-radius: 5px; padding: 7px 10px; children: [ prompt, entry ]; spacing: 10px; }}
prompt {{ text-color: @primary; }}
entry {{ placeholder: "Switch window..."; placeholder-color: @muted; }}
listview {{ lines: 7; columns: 1; spacing: 4px; fixed-height: false; border: 0px; }}
element {{ padding: 7px 10px; border-radius: 5px; spacing: 10px; }}
element selected.normal, element selected.active {{ background-color: {t['sel']}; border: 1px; border-color: @primary; text-color: #ffffff; }}
element-icon {{ size: 22px; }}
""", encoding="utf-8")


def write_tmux(home: Path, t: dict):
    (home / ".tmux.conf").write_text(f"""# Cyber-Ops Theme — Minimalist Tactical Tmux ({t['badge']})
set -g default-terminal "tmux-256color"
set -as terminal-overrides ",*:Tc"
set -g history-limit 50000
set -g mouse on
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
set -sg escape-time 10

bind -n M-Left select-pane -L
bind -n M-Right select-pane -R
bind -n M-Up select-pane -U
bind -n M-Down select-pane -D
bind r source-file ~/.tmux.conf \\; display-message "◈ tmux reloaded"

set -g pane-border-style "fg=#1e293b"
set -g pane-active-border-style "fg={t['primary']}"
set -g message-style "bg={t['surface']},fg={t['primary']},bold"
setw -g mode-style "bg={t['sel']},fg=#ffffff,bold"

set -g status on
set -g status-interval 1
set -g status-position bottom
set -g status-style "bg={t['bg']},fg=#94a3b8"
set -g status-left-length 50
set -g status-right-length 120

set -g status-left "#[fg=#334155]⟦ #[fg={t['primary']},bold]◈ #[fg=#e2e8f0]#( awk -F= '$1==\"CYBER_ALIAS\"{{print $2}}' ${{XDG_CONFIG_HOME:-$HOME/.config}}/cyber-ops/state 2>/dev/null || echo operator ) #[fg=#334155]│ #[fg=#94a3b8]#S #[fg=#334155]⟧ "
setw -g window-status-separator ""
setw -g window-status-format "#[fg=#334155] ⟦ #[fg=#64748b]#I:#W #[fg=#334155]⟧"
setw -g window-status-current-format "#[fg=#334155] ⟦ #[fg={t['primary']},bold]▶ #[fg=#e2e8f0]#I:#W #[fg=#334155]⟧"

set -g status-right "#( tgt=$(awk -F= '$1==\"CYBER_TARGET\"{{print $2}}' ${{XDG_CONFIG_HOME:-$HOME/.config}}/cyber-ops/state 2>/dev/null); \\
  [ -n \\"$tgt\\" ] && printf '#[fg=#334155]⟦ #[fg={t['primary']},bold]◎ %s #[fg=#334155]⟧ ' \\"$tgt\\"; \\
  ip_out=''; \\
  for i in tun0 tun1 tap0 wg0; do [ -d /sys/class/net/$i ] && a=$(ip -4 -o addr show dev $i 2>/dev/null | awk '{{split($4,x,\\"/\\"); print x[1]; exit}}') && [ -n \\"$a\\" ] && {{ ip_out=\\"$i:$a\\"; break; }}; done; \\
  [ -z \\"$ip_out\\" ] && ip_out=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{{for(i=1;i<=NF;i++){{if($i==\\"dev\\")d=$(i+1); if($i==\\"src\\")s=$(i+1)}}}} END{{if(d&&s) print d\\":\\"s}}'); \\
  [ -n \\"$ip_out\\" ] && printf '#[fg=#334155]⟦ #[fg={t['primary']}]⛨ #[fg=#94a3b8]%s #[fg=#334155]⟧ ' \\"$ip_out\\" \\
)#[fg=#334155]⟦ #[fg=#94a3b8]%Y-%m-%d %H:%M:%S #[fg=#334155]⟧"
""", encoding="utf-8")


def write_gnome_shell_theme(home: Path, t: dict):
    """Generate native GNOME Shell User Theme (Top Bar, Dock, Quick Settings & Wayland Alt+Tab HUD)."""
    gs_dir = home / ".themes" / "Cyber-Ops" / "gnome-shell"
    gs_dir.mkdir(parents=True, exist_ok=True)
    (gs_dir / "gnome-shell.css").write_text(f"""/* Cyber-Ops Theme — Native GNOME Shell Override ({t['badge']}) */
@import url("resource:///org/gnome/shell/theme/gnome-shell-dark.css");

stage {{
  font-family: "JetBrainsMono Nerd Font", "Noto Sans", sans-serif;
}}

/* Top Bar — Obsidian Black + Team Neon Bottom Hairline */
#panel {{
  background-color: rgba(5, 7, 12, 0.94);
  border-bottom: 1.5px solid rgba({t['primary_rgb']}, 0.68);
  height: 30px;
  font-weight: 600;
}}
#panel .panel-button {{
  color: #e2e8f0;
  border-radius: 4px;
}}
#panel .panel-button:hover,
#panel .panel-button:active,
#panel .panel-button:checked {{
  background-color: rgba({t['primary_rgb']}, 0.18);
  color: {t['primary']};
  box-shadow: inset 0 -2px 0 {t['primary']};
}}
#panel .clock {{
  color: #f8fafc;
  letter-spacing: 0.5px;
}}

/* Native Wayland Alt+Tab / Super+Tab Cyberpunk Window Switcher */
.switcher-popup {{
  padding: 10px;
  spacing: 12px;
}}
.switcher-list {{
  background-color: rgba(5, 8, 15, 0.94);
  border: 1.5px solid rgba({t['primary_rgb']}, 0.85);
  border-radius: 10px;
  padding: 18px;
  box-shadow: 0 0 28px rgba({t['primary_rgb']}, 0.22), 0 12px 32px rgba(0, 0, 0, 0.85);
  color: #e2e8f0;
}}
.switcher-list .item-box {{
  border-radius: 8px;
  padding: 10px;
  border: 1px solid transparent;
}}
.switcher-list .item-box:selected,
.switcher-list .item-box:focus,
.switcher-list .item-box:hover {{
  background-color: {t['sel']};
  border: 1.5px solid {t['primary']};
  color: #ffffff;
  box-shadow: 0 0 14px rgba({t['primary_rgb']}, 0.30);
}}
.switcher-list .switcher-list-item-container {{
  spacing: 12px;
}}

/* Floating Bottom Dock Glass Pod */
#dash .dash-background {{
  background-color: rgba(5, 8, 15, 0.88);
  border: 1px solid rgba({t['primary_rgb']}, 0.62);
  border-radius: 14px;
  box-shadow: 0 8px 26px rgba(0, 0, 0, 0.78);
}}
.dash-label {{
  background-color: {t['surface']};
  border: 1px solid rgba({t['primary_rgb']}, 0.70);
  color: #e2e8f0;
  border-radius: 5px;
}}

/* Menus, Quick Settings, Calendar, Notifications & OSD */
.popup-menu-content,
.quick-settings,
.osd-window,
.modal-dialog {{
  background-color: rgba(7, 9, 16, 0.96);
  border: 1px solid rgba({t['primary_rgb']}, 0.55);
  border-radius: 10px;
  color: #e2e8f0;
  box-shadow: 0 10px 30px rgba(0, 0, 0, 0.80);
}}
.quick-toggle {{
  background-color: {t['card']};
  border: 1px solid rgba(51, 65, 85, 0.55);
  color: #cbd5e1;
}}
.quick-toggle:checked,
.quick-toggle:checked:hover {{
  background-color: {t['sel']};
  border: 1px solid {t['primary']};
  color: {t['primary']};
}}
.popup-menu-item:hover,
.popup-menu-item:focus {{
  background-color: rgba({t['primary_rgb']}, 0.20);
  color: #ffffff;
}}
.message {{
  background-color: {t['card']};
  border: 1px solid rgba({t['primary_rgb']}, 0.35);
  border-radius: 8px;
}}
.search-entry {{
  background-color: {t['surface']};
  border: 1px solid rgba(51, 65, 85, 0.80);
  border-radius: 8px;
  color: #e2e8f0;
}}
.search-entry:focus {{
  border: 1.5px solid {t['primary']};
  box-shadow: 0 0 12px rgba({t['primary_rgb']}, 0.25);
}}
.workspace-thumbnail-indicator {{
  border: 2px solid {t['primary']};
  border-radius: 4px;
}}
.window-caption {{
  background-color: {t['surface']};
  border: 1px solid {t['primary']};
  color: #e2e8f0;
  border-radius: 6px;
}}
""", encoding="utf-8")


def main():
    p = argparse.ArgumentParser(description="Render Cyber-Ops Theme files.")
    p.add_argument("--team", default="purple", choices=["purple", "red", "blue"])
    p.add_argument("--alias", default="operator")
    args = p.parse_args()

    home = Path.home()
    xdg_cfg = Path(os.environ.get("XDG_CONFIG_HOME", str(home / ".config")))
    t = TEAMS[args.team]
    vm_mode = is_vm()

    write_ghostty(xdg_cfg, t, vm_mode)
    write_omp(xdg_cfg, t)
    write_gtk(xdg_cfg, t)
    write_gnome_shell_theme(home, t)
    write_firefox(home, t)
    write_rofi(xdg_cfg, t, args.alias)
    write_tmux(home, t)


if __name__ == "__main__":
    main()
