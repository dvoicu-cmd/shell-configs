if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# vcpkg
export VCPKG_ROOT="$HOME/vcpkg"
export PATH="$VCPKG_ROOT:$PATH"
export PATH="/opt/homebrew/opt/bison/bin:$PATH"

# Java config
export JAVA_HOME=$HOME/Library/Java/JavaVirtualMachines/jdk-21.0.2.jdk/Contents/Home
export ANDROID_HOME=$HOME/Library/Android/sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools

# Rosetta aliasing
alias arm="env /usr/bin/arch -arm64e /bin/zsh --login"
alias intel="env /usr/bin/arch -x86_64 /bin/zsh --login"
alias ibrew="env /usr/bin/arch -x86_64 /usr/local/bin/brew"

# Rust / cargo (rustup-managed, arm64 native -- must precede /usr/local/bin homebrew rust)
export PATH="$HOME/.cargo/bin:$PATH"

# nvim aliasing and loading items.
alias vim="nvim"
export EDITOR="nvim"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
nvm use default --silent

alias pyenv-fix='rm ~/.pyenv/shims/.pyenv-shim'
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

# c++ & c compiler config
alias g++="g++ -std=c++20"

# History behavior
HISTSIZE=50000
SAVEHIST=50000
setopt hist_ignore_dups
setopt share_history
setopt inc_append_history
setopt extended_history

# Print ascii art when done
ASCII_ART=$HOME/smile.txt
echo "$(cat $ASCII_ART)"

# opencode
export PATH=/Users/dvoicu/.opencode/bin:$PATH
export OPENCODE_PORT="${OPENCODE_PORT:-4100}"

# Load private environment variables for OpenCode and its background service.
opencode() (
  set -a
  source "$HOME/.config/opencode/.env" || exit
  set +a
  command opencode "$@"
)

if [[ -n "$TMUX" ]]; then
  tmux set-option -gq @opencode_port "$OPENCODE_PORT"
  tmux set-environment -g OPENCODE_PORT "$OPENCODE_PORT"
fi

opencode-export() {
  local port="${1:-${OPENCODE_PORT:-4100}}"

  export OPENCODE_PORT="$port"

  if [[ -n "$TMUX" ]]; then
    tmux set-option -gq @opencode_port "$port"
    tmux set-environment -g OPENCODE_PORT "$port"
  fi

  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    printf "opencode-export: port %s already in use, attaching instead\n" "$port"
    opencode attach "http://127.0.0.1:$port"
    return
  fi

  printf "opencode-export: starting opencode on port %s\n" "$port"
  opencode -c --port "$port"
}

opencode-stop() {
  local port="${1:-${OPENCODE_PORT:-4100}}"
  local pid

  pid="$(lsof -tiTCP:"$port" -sTCP:LISTEN 2>/dev/null | head -n1)"
  if [[ -z "$pid" ]]; then
    printf "opencode-stop: no listener on port %s\n" "$port"
    return 0
  fi

  printf "opencode-stop: stopping pid %s on port %s\n" "$pid" "$port"
  kill -TERM "$pid" 2>/dev/null

  sleep 0.3
  if lsof -tiTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    printf "opencode-stop: still running, force killing\n"
    kill -KILL "$pid" 2>/dev/null
  fi

  if [[ -n "$TMUX" ]]; then
    tmux set-option -gq @opencode_port ""
    tmux set-environment -gru OPENCODE_PORT 2>/dev/null || true
  fi
}

alias opencode-down='opencode-stop'
alias opencode-serve='opencode-export'

# Enable zsh completion system (Tab completion with menu selection).
autoload -Uz compinit
compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
if [[ -n "$LS_COLORS" ]]; then
  zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}" 'di=38;2;69;125;255'
else
  zstyle ':completion:*' list-colors 'di=38;2;69;125;255'
fi


# bun completions
[ -s "/Users/dvoicu/.bun/_bun" ] && source "/Users/dvoicu/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# Show current VCS branch in the prompt.
autoload -Uz add-zsh-hook vcs_info colors
colors
setopt prompt_subst
zstyle ':vcs_info:*' use-prompt-escapes true
zstyle ':vcs_info:git:*' formats ' %F{#d7834f}- git:[%b]%f'
zstyle ':vcs_info:*' enable git
add-zsh-hook precmd vcs_info
PROMPT='%F{#5faf5f}%n@%m%f %F{#457dff}%1~%f${vcs_info_msg_0_} %F{#5faf5f}%#%f '
RPROMPT=

# Enable richer zsh globbing so you can recurse and filter files without find.
setopt extended_glob
# Examples: ls **/*.ts (recursive), rm **/*.log(.) (regular files only), print -l **/*(.om[1,10]) (10 oldest files).

# Let directory paths behave like `cd` so you can jump around faster.
setopt auto_cd
# Example: typing `..`, `~/Desktop`, or `project/src` changes into that directory.

# Toggle macOS desktop icons/files visibility.
alias desktop-hide='defaults write com.apple.finder CreateDesktop -bool false && killall Finder'
alias desktop-show='defaults write com.apple.finder CreateDesktop -bool true && killall Finder'

# Keep Option+Arrow and Option+Delete working across terminals and tmux versions.
for keymap in emacs viins; do
  bindkey -M $keymap '^A' beginning-of-line
  bindkey -M $keymap '^E' end-of-line
  bindkey -M $keymap '^[b' backward-word
  bindkey -M $keymap '^[f' forward-word
  bindkey -M $keymap '^[[1;3D' backward-word
  bindkey -M $keymap '^[[1;3C' forward-word
  bindkey -M $keymap '^[[1;9D' backward-word
  bindkey -M $keymap '^[[1;9C' forward-word
  bindkey -M $keymap '^[^?' backward-kill-word
  bindkey -M $keymap '^[^H' backward-kill-word
done

# Claude Code — skip permission prompts
alias claude='claude --dangerously-skip-permissions'

# Echo p five times
alias p='echo p p p p p'

# Keep zsh in emacs mode so Esc does not switch into vi command mode.
bindkey -e


# Load Angular CLI autocompletion.
source <(ng completion script)
