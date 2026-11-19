# Exit early, skip env and path stuff for non-interactive shells
[[ $- == *i* ]] || return

# ==============================================================================
# ENVIRONMENT & SHELL OPTIONS (Essential)
# ==============================================================================
export EDITOR=vim
[[ -z "${LANG}" ]] && export LANG=en_US.UTF-8

# Setup unified system paths
typeset -U path fpath

# ==============================================================================
# RUNTIME / PACKAGE MANAGER MANIFESTS (Homebrew, Nix)
# ==============================================================================
# Detect and initialize Homebrew/Linuxbrew
if [[ "$OSTYPE" == "darwin"* ]]; then
  BREW_EXE="/opt/homebrew/bin/brew"
else
  BREW_EXE="/home/linuxbrew/.linuxbrew/bin/brew"
fi

if [[ -x "$BREW_EXE" ]]; then
  eval "$("$BREW_EXE" shellenv)"
fi
unset BREW_EXE

# ==============================================================================
# EXECUTABLE PATH SEEDING & FILTERING
# ==============================================================================
path=(
  "${XDG_BIN_HOME:-${HOME}/.local/bin}"
  "${GOPATH:-${HOME}/go}/bin"
  "${HOME}/.cargo/bin"
  $path
)

# History config
export HISTSIZE=10000
export SAVEHIST=10000
export HISTFILE="${XDG_STATE_HOME:-${HOME}/.local/state}/zsh_history"

# Shell adjustments
WORDCHARS=${WORDCHARS//[\/]/} # Remove path separator from word characters

setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt auto_cd
setopt extended_glob
setopt no_case_glob

# Disable flow control terminal freezing (Ctrl+s, Ctrl+q)
[[ -t 0 ]] && stty -ixon -ixoff

# Load runtime environment variables
export LS_COLORS="di=01;36:ln=35:so=32:pi=33:ex=31:bd=01;36:cd=01;33:su=01;31:sg=01;35:tw=00;32:ow=00;34"
if [[ "${OSTYPE}" == "darwin"* ]]; then
  export CLICOLOR=1
  export LSCOLORS="GxFxCxDxBxegedabagaced"
fi

# ==============================================================================
# COMPLETION ENGINE CONFIGURATION & BEHAVIOR
# ==============================================================================

# Inject completion paths *before* initialization steps
if [[ -d "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-completions" ]]; then
  . "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-completions/zsh-completions.plugin.zsh"
fi

if [[ -d "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh/completions" ]]; then
  fpath=("${XDG_DATA_HOME:-${HOME}/.local/share}/zsh/completions" $fpath)
fi

LISTMAX=200
zmodload zsh/complist
typeset -g compdump="${XDG_CACHE_HOME:-$HOME/.cache}/zcompdump"
autoload -Uz compinit

# Simplified cache validation (Requires global extended_glob already active)
if [[ -f $compdump(#qN.m-1) ]]; then
  compinit -C -d "$compdump"
else
  compinit -i -d "$compdump"
fi

# Background file tracking compile
{ [[ ! "$compdump.zwc" -nt "$compdump" ]] && zcompile "$compdump"; } &|

comp-rebuild() {
  local compdump="${XDG_CACHE_HOME:-${HOME}/.cache}/zcompdump"
  rm -f -- "$compdump" "$compdump.zwc"
  autoload -Uz compinit && compinit -i -d "$compdump"
  echo "Completion cache rebuilt."
}

_comp_options+=(globdots)

# Core layout styling rules
zstyle ':completion:*:*:*:*:*' menu select
zstyle ':completion:*' users root "${USER}"
zstyle ':completion:*' use-ip true
zstyle ':completion:*' list-colors "${(@s.:.)LS_COLORS}"
zstyle ':completion:*:functions' ignored-patterns '_*'
zstyle ':completion::complete:*' use-cache on
zstyle ':completion::complete:*' cache-path "${XDG_CACHE_HOME:-${HOME}/.cache}/zcompcache"

# Fuzzy and case transformations
zstyle ':completion:*' matcher-list \
  'm:{a-zA-Z}={A-Za-z}' \
  'r:|[._-]=* r:|=*' \
  'l:|=* r:|=*' \
  'm:{[:lower:]}={[:upper:]}' \
  'm:{[:upper:]}={[:lower:]}'

zstyle ':completion:*' special-dirs true

# Context formatting overrides (kill process mapping, manual outputs)
zstyle ':completion:*:*:*:*:processes' command "ps -u $USER -o pid,user,comm -w -w"
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#) ([0-9a-z-]#)*=01;34=0=01'
zstyle ':completion:*:manuals' separate-sections true
zstyle ':completion:*:manuals.(^1*)' insert-sections true

# ==============================================================================
# ALIAS DEFINITIONS
# ==============================================================================
alias grep="grep --color=auto"

# Bat replacements
if command -v bat >/dev/null; then
  alias cat="bat -pp"
  alias less="bat --paging=always"
  alias more="bat --paging=always"
  export PAGER="less -RF"
  export MANPAGER="sh -c 'col -bx | bat -l man -p'"
  export MANROFFOPT="-c"
fi

# Eza replacements vs legacy fallback mapping
if command -v eza >/dev/null; then
  alias ls="eza --icons=auto --group-directories-first"
  alias ll="eza -lh --icons=auto --group-directories-first --git"
  alias la="eza -lah --icons=auto --group-directories-first --git"
  alias tree="eza --tree --icons=auto --group-directories-first"
else
  alias tree="tree -C"
  if [[ "${OSTYPE}" == "darwin"* ]]; then
    alias ls="ls -GFh"
  else
    alias ls="ls --color=auto -Fh"
  fi
fi

# ==============================================================================
# KEYBINDINGS & VI MODE ADJUSTMENTS
# ==============================================================================
bindkey -v
export KEYTIMEOUT=1

bindkey "^?" backward-delete-char # Fix backspace behavior
bindkey '^r' history-incremental-search-backward
bindkey '^s' history-incremental-search-forward
bindkey '^p' up-line-or-history
bindkey '^n' down-line-or-history
bindkey '^w' backward-kill-word
bindkey '^a' beginning-of-line
bindkey '^e' end-of-line
bindkey '^k' kill-line
bindkey '^u' backward-kill-line
bindkey '^y' yank
bindkey -M vicmd '^y' yank

# Command line buffer actions
autoload edit-command-line && zle -N edit-command-line
bindkey '^v' edit-command-line
bindkey -M vicmd "^v" edit-command-line

# escape key to close menu selection
bindkey -M menuselect '^[' undo

# Dynamic block configurations for keymap mutations
_set_cursor_shape() {
  case ${KEYMAP} in
  vicmd) print -n "\e[1 q" ;;
  viins | main | isearch) print -n "\e[5 q" ;;
  *) print -n "\e[5 q" ;;
  esac
}

zle-keymap-select() { _set_cursor_shape; }
zle-line-init() {
  zle -K viins
  _set_cursor_shape
}
zle -N zle-keymap-select
zle -N zle-line-init

autoload -Uz add-zsh-hook
add-zsh-hook precmd _set_cursor_shape

for keymap in viins vicmd; do
  # Option / Alt + Left & Right
  bindkey -M "$keymap" '\eb' backward-word     # Ghostty macOS
  bindkey -M "$keymap" '\ef' forward-word      # Ghostty macOS
  bindkey -M "$keymap" '\e[1;3D' backward-word # Linux terminals & VS Code
  bindkey -M "$keymap" '\e[1;3C' forward-word  # Linux terminals & VS Code
  bindkey -M "$keymap" '\e\e[D' backward-word  # Tmux / Esc+ fallback
  bindkey -M "$keymap" '\e\e[C' forward-word   # Tmux / Esc+ fallback

  # Ctrl + Left & Right
  bindkey -M "$keymap" '\e[1;5D' backward-word
  bindkey -M "$keymap" '\e[5D' backward-word
  bindkey -M "$keymap" '\e[1;5C' forward-word
  bindkey -M "$keymap" '\e[5C' forward-word

  # PageUp / PageDown history search
  bindkey -M "$keymap" '\e[5~' history-beginning-search-backward
  bindkey -M "$keymap" '\e[6~' history-beginning-search-forward
done

# Shift + Tab reverse menu completion (Insert mode)
bindkey -M viins '\e[Z' reverse-menu-complete

# ==============================================================================
# THIRD-PARTY TOOLS & PROMPT EXTENSIONS
# ==============================================================================

# Starship Prompt setup
if command -v starship >/dev/null; then
  eval "$(starship init zsh)"
else
  PROMPT='%n@%m %1~ %# '
fi

# Modern completion enhancements plugins
if [ -d "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-autosuggestions" ]; then
  ZSH_AUTOSUGGEST_STRATEGY=(history completion)
  . "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh"
  bindkey -M viins '^@' autosuggest-accept
fi

if [ -d "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-syntax-highlighting" ]; then
  . "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-syntax-highlighting/zsh-syntax-highlighting.plugin.zsh"
fi

# Language runtimes and jump wrappers
if command -v zoxide >/dev/null; then
  eval "$(zoxide init --cmd=cd zsh)"
fi

# Local environment variables definitions sandbox fallback loader
if [[ -e ~/.zshrc.local.zsh ]]; then
  . ~/.zshrc.local.zsh
fi

# Keep only real physical directories
path=($^path(N-/))
fpath=($^fpath(N-/))
