# shellcheck disable=SC1090,SC1091

# Exit early, skip env and path stuff for non-interactive shells
[[ $- == *i* ]] || return

# ==============================================================================
# ENVIRONMENT & SHELL OPTIONS (Essential)
# ==============================================================================
export EDITOR=vim
[[ -z "${LANG}" ]] && export LANG=en_US.UTF-8
PS1='\[\e[1;32m\]\u@\h\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]\$ '

# ==============================================================================
# RUNTIME / PACKAGE MANAGER MANIFESTS (Homebrew, Linuxbrew)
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
export PATH="${XDG_BIN_HOME:-${HOME}/.local/bin}:${GOPATH:-${HOME}/go}/bin:${HOME}/.cargo/bin:${PATH}"

# History config
HISTCONTROL=ignorespace:erasedups
HISTSIZE=10000
HISTFILESIZE=10000
HISTFILE="${XDG_STATE_HOME:-${HOME}/.local/state}/bash_history"

# Shell adjustments
shopt -s autocd
shopt -s nocaseglob
shopt -s histappend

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
if ! declare -F _completion_loader >/dev/null; then
  # Load global system bash completions
  if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    . /usr/share/bash-completion/bash_completion
  fi

  # Load Homebrew explicit completions
  if [[ -n "${HOMEBREW_PREFIX}" ]]; then
    if [[ -r "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh" ]]; then
      . "${HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"
    elif [[ -d "${HOMEBREW_PREFIX}/etc/bash_completion.d" ]]; then
      for completion in "${HOMEBREW_PREFIX}/etc/bash_completion.d/"*; do
        [[ -r "$completion" ]] && . "$completion"
      done
      unset completion
    fi
  fi
fi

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

# ==============================================================================
# THIRD-PARTY TOOLS & PROMPT EXTENSIONS
# ==============================================================================
# Starship Prompt setup
if command -v starship >/dev/null; then
  eval "$(starship init bash)"
fi

# Language runtimes and jump wrappers
if command -v zoxide >/dev/null; then
  eval "$(zoxide init --cmd=cd bash)"
fi

# Local environment variables
if [[ -e ~/.bashrc.local.bash ]]; then
  . ~/.bashrc.local.bash
fi

# Keep only real, absolute, unique directories in PATH
clean_path() {
  [[ -z "$PATH" ]] && return 0

  local IFS=:
  local dir
  local -a input_paths output_paths=()
  local -A seen=()
  read -r -a input_paths <<<"$PATH"

  for dir in "${input_paths[@]}"; do
    [[ "$dir" != /* || ! -d "$dir" ]] && continue
    [[ -n "${seen[$dir]}" ]] && continue

    seen[$dir]=1
    output_paths+=("$dir")
  done

  PATH="${output_paths[*]}"
}

clean_path
unset clean_path
