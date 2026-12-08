# =============================================================================
# geoduck — .bashrc  (Catppuccin Frappé)
# =============================================================================

# ble.sh — must be first for autocompletion theming
[[ $- == *i* ]] && source ~/.local/share/blesh/ble.sh --noattach

case $- in
*i*) ;; *) return ;;
esac

# --- History -----------------------------------------------------------------
HISTCONTROL=ignoreboth
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend
shopt -s checkwinsize

# --- Lesspipe ----------------------------------------------------------------
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# --- Catppuccin Frappé — LS_COLORS ------------------------------------------
# Frappé: Text #c6d0f5, Mauve #ca9ee6, Blue #8caaee, Green #a6d189,
#         Red #e78284, Peach #ef9f76, Yellow #e5c890, Teal #81c8be
export LS_COLORS="\
di=1;34:\
ln=35:\
so=32:\
pi=33:\
ex=1;32:\
bd=34;46:\
cd=34;43:\
su=30;41:\
sg=30;46:\
tw=30;42:\
ow=34;42:\
"

# --- bash completion ---------------------------------------------------------
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

# Completion UX improvements
bind 'set colored-stats on'
bind 'set colored-completion-prefix on'
bind 'set completion-ignore-case on'
bind 'set show-all-if-ambiguous on'
bind 'set menu-complete-display-prefix on'

# --- ble.sh Catppuccin Frappé theme -----------------------------------------
# Applied after ble.sh loads; sets syntax highlight + completion menu colors
bleopt prompt_ps1_final=''
ble-face -s auto_complete fg=#737994,bg=#303446
#ble-face -s cmdinfo_cd_projects fg=#8caaee
ble-face -s command_builtin fg=#ef9f76,bold
ble-face -s command_builtin_dot fg=#e78284,bold
ble-face -s command_function fg=#a6d189
ble-face -s command_file fg=#a6d189
ble-face -s command_keyword fg=#ca9ee6,bold
ble-face -s command_alias fg=#81c8be
#ble-face -s command_error fg=#e78284
ble-face -s syntax_error fg=#e78284,underline
ble-face -s filename_directory fg=#8caaee,bold
ble-face -s filename_link fg=#ca9ee6
ble-face -s filename_executable fg=#a6d189
#ble-face -s varname_global fg=#ef9f76
#ble-face -s varname_local fg=#e5c890
ble-face -s region_insert fg=#c6d0f5,bg=#414559

# --- Path additions ----------------------------------------------------------
export PATH="$HOME/.local/bin:$HOME/bin:$PATH"
export PATH="$PATH:/opt/nvim-linux-x86_64/bin"

# --- Starship prompt ---------------------------------------------------------
export STARSHIP_CONFIG="$HOME/.config/starship.toml"
eval "$(starship init bash)"

# --- eza (modern ls) ---------------------------------------------------------
if command -v eza &>/dev/null; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lah --icons --group-directories-first --git'
  alias lt='eza --tree --level=2 --icons'
  alias ltt='eza --tree --level=3 --icons'
else
  alias ls='ls --color=auto'
  alias ll='ls -lah --color=auto'
fi

# --- bat (modern cat) --------------------------------------------------------
_bat_cmd=""
command -v bat &>/dev/null && _bat_cmd="bat"
command -v batcat &>/dev/null && _bat_cmd="batcat"
if [ -n "$_bat_cmd" ]; then
  alias cat="$_bat_cmd --style=plain --theme='Catppuccin Frappe'"
  alias catp="$_bat_cmd --theme='Catppuccin Frappe'"
fi

# --- fzf — Catppuccin Frappé -------------------------------------------------
if command -v fzf &>/dev/null; then
  export FZF_DEFAULT_OPTS="\
--color=bg+:#414559,bg:#303446,spinner:#f2d5cf,hl:#e78284 \
--color=fg:#c6d0f5,header:#e78284,info:#ca9ee6,pointer:#f2d5cf \
--color=marker:#babbf1,fg+:#c6d0f5,prompt:#ca9ee6,hl+:#e78284 \
--height 40% --layout=reverse --border"
  [ -f ~/.fzf.bash ] && source ~/.fzf.bash
fi

# --- Navigation --------------------------------------------------------------
alias ..='cd ..'
alias ...='cd ../..'
alias grep='grep --color=auto'
alias df='df -h'
alias du='du -sh'
alias ports='ss -tlnp'
alias myip='curl -s ifconfig.me && echo'
alias reload='source ~/.bashrc'

# --- Homelab: SSH shortcuts --------------------------------------------------
alias mgmt='ssh mgmt-bastion'
alias pve='ssh proxmox'
alias media='ssh svc-media'
alias docs='ssh svc-docs'
alias nas='ssh nas'

# --- Docker ------------------------------------------------------------------
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias dlog='docker compose logs -f'
alias dup='docker compose up -d'
alias ddown='docker compose down'

# --- Git ---------------------------------------------------------------------
alias gs='git status'
alias glog='git log --oneline --graph --decorate --all'
alias gd='git diff'
alias gaa='git add -A'
alias gcm='git commit -m'

# --- Proxmox helpers (via SSH) -----------------------------------------------
pctlist() { ssh proxmox "pct list"; }
vmlist() { ssh proxmox "qm list"; }

# --- NVM ---------------------------------------------------------------------
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# --- Cargo (Rust) ------------------------------------------------------------
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# --- Fly.io ------------------------------------------------------------------
export FLYCTL_INSTALL="$HOME/.fly"
export PATH="$FLYCTL_INSTALL/bin:$PATH"

# --- ble.sh attach (must be last) --------------------------------------------
[[ ${BLE_VERSION-} ]] && ble-attach
export GPG_TTY=$(tty)

# --- Custome bash function ---------------------------------------------------
broute() {
  if [ -z "$1" ]; then
    echo "Usage: broute <route-slug>"
    return 1
  fi
  local template=~/adventure_platform/templates/bikepacking-route-template.md
  local dest=~/adventure_platform/routes/drafts/bikepacking/"$1".md
  if [ -f "$dest" ]; then
    echo "Already exists: $dest"
    return 1
  fi
  cp "$template" "$dest"
  echo "Created $dest"
}

groute() {
  if [ -z "$1" ]; then
    echo "Usage: groute <route-slug>"
    return 1
  fi
  local template=~/adventure_platform/templates/gravel-day-route-template.md
  local dest=~/adventure_platform/routes/drafts/gravel-day/"$1".md
  if [ -f "$dest" ]; then
    echo "Already exists: $dest"
    return 1
  fi
  cp "$template" "$dest"
  echo "Created $dest"
}
export PATH="$HOME/.local/bin:$PATH"

# vja-task-cli short names
alias project='vja-project'
alias dash='vja-dashboard'
alias main='tmuxp load main'
export PATH="$HOME/.local/bin:$PATH"
