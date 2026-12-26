# Exit early, skip env and path stuff for non-interactive shells
[[ $- == *i* ]] || return

# ==============================================================================
# ENVIRONMENT & SHELL OPTIONS (Essential)
# ==============================================================================
export EDITOR=vim
[[ -z "${LANG}" ]] && export LANG=en_US.UTF-8
PROMPT='%n@%m %1~ %# '

# Setup unified system paths
typeset -U path fpath

# ==============================================================================
# RUNTIME / PACKAGE MANAGER MANIFESTS (Homebrew, Nix)
# ==============================================================================
# Detect and initialize Homebrew/Linuxbrew
if [[ -e "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -e "/home/linuxbrew/.linuxbrew/bin/brew" ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# ==============================================================================
# EXECUTABLE PATH SEEDING & FILTERING
# ==============================================================================
path=(
  "${XDG_BIN_HOME:-${HOME}/.local/bin}"
  "${HOME}/go/bin"
  "${HOME}/.cargo/bin"
  $path
)

# History config
HISTSIZE=10000
SAVEHIST=10000
HISTFILE="${XDG_STATE_HOME:-${HOME}/.local/state}/zsh_history"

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
  rm -f -- "$compdump" "$compdump.zwc"
  compinit -i -d "$compdump"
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
  'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' \
  '+r:|[._-]=* r:|=*' \
  '+l:|=* r:|=*'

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
alias tree="tree -C"
alias ls="ls --color=auto -Fh" # Supported by MacOS since 12 Monterey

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
fi

bindkey -e

# Custom key bindings for the default keymap
autoload edit-command-line && zle -N edit-command-line
bindkey '^v' edit-command-line

# Option / Alt + Left & Right
bindkey '\eb' backward-word     # Ghostty macOS
bindkey '\ef' forward-word      # Ghostty macOS
bindkey '\e[1;3D' backward-word # Linux terminals & VS Code
bindkey '\e[1;3C' forward-word  # Linux terminals & VS Code
bindkey '\e\e[D' backward-word  # Tmux / Esc+ fallback
bindkey '\e\e[C' forward-word   # Tmux / Esc+ fallback

# Ctrl + Left & Right
bindkey '\e[1;5D' backward-word
bindkey '\e[5D' backward-word
bindkey '\e[1;5C' forward-word
bindkey '\e[5C' forward-word

# Shift + Tab reverse menu completion
bindkey '\e[Z' reverse-menu-complete

# ==============================================================================
# THIRD-PARTY TOOLS & PROMPT EXTENSIONS
# ==============================================================================

# Starship Prompt setup
if command -v starship >/dev/null; then
  eval "$(starship init zsh)"
fi

# Modern completion enhancements plugins
if [ -d "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-autosuggestions" ]; then
  ZSH_AUTOSUGGEST_STRATEGY=(history completion)
  ZSH_AUTOSUGGEST_MANUAL_REBIND=1
  . "${XDG_DATA_HOME:-${HOME}/.local/share}/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh"
  bindkey '^@' autosuggest-accept # Ctrl+Space to accept autosuggestions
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
