# Java config
export JAVA_HOME=$HOME/Library/Java/JavaVirtualMachines/jdk-21.0.2.jdk/Contents/Home
export ANDROID_HOME=$HOME/Library/Android/sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools

# Rosetta aliasing
alias arm="env /usr/bin/arch -arm64e /bin/zsh --login"
alias intel="env /usr/bin/arch -x86_64 /bin/zsh --login"

# Rust / cargo (rustup-managed, arm64 native -- must precede /usr/local/bin homebrew rust)
export PATH="$HOME/.cargo/bin:$PATH"

# nvim aliasing and loading items.
alias vim="nvim"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
nvm use default --silent

# Python venv config
# If shell startup hangs for 60s with "pyenv: cannot rehash: couldn't acquire lock",
# a stale lock file is the cause. Fix: rm ~/.pyenv/shims/.pyenv-shim
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

# c++ & c compiler config
alias g++="g++ -std=c++20"

# Print ascii art when done
ASCII_ART=$HOME/smile.txt
echo "$(cat $ASCII_ART)"

# opencode
export PATH=/Users/dvoicu/.opencode/bin:$PATH
export OPENCODE_PORT="${OPENCODE_PORT:-4100}"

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


# bun completions
[ -s "/Users/dvoicu/.bun/_bun" ] && source "/Users/dvoicu/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
