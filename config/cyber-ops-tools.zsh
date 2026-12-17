# Cyber-Ops Theme — Unified CLI Palette (fzf, bat, man, grep, ip)
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"

export BAT_THEME="ansi"
if (( ! $+commands[bat] )) && (( $+commands[batcat] )); then
  alias bat='batcat'
fi

export FZF_DEFAULT_OPTS="
  --color=bg+:#111624,bg:-1,spinner:#00e5ff,hl:#ff003c
  --color=fg:#e2e8f0,header:#7c3aed,info:#94a3b8,pointer:#00e5ff
  --color=marker:#00e5a3,fg+:#ffffff,prompt:#00e5ff,hl+:#ff335c
  --color=border:#334155
  --border=sharp
  --prompt='◈ ❯ '
  --pointer='▶'
  --marker='✚'
"

export LESS_TERMCAP_mb=$'\e[1;38;2;255;0;60m'
export LESS_TERMCAP_md=$'\e[1;38;2;0;229;255m'
export LESS_TERMCAP_me=$'\e[0m'
export LESS_TERMCAP_so=$'\e[1;48;2;15;23;42;38;2;248;250;252m'
export LESS_TERMCAP_se=$'\e[0m'
export LESS_TERMCAP_us=$'\e[4;38;2;148;163;184m'
export LESS_TERMCAP_ue=$'\e[0m'
export GROFF_NO_SGR=1

alias grep='grep --color=auto'
alias ip='ip -color=auto'
