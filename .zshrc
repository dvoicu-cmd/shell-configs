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

# _opencode-session
# args: none
# prints: current tmux session name
# returns non-zero when not in tmux.
_opencode-session() {
  emulate -L zsh
  setopt localoptions noxtrace

  [[ -n "$TMUX" ]] || return 1
  tmux display-message -p '#S'
}

# _opencode-port
# args: <tmux-session>
# prints: exported opencode port for that tmux session
# checks @opencode_port first, then OPENCODE_PORT in tmux env.
_opencode-port() {
  emulate -L zsh
  setopt localoptions noxtrace

  local session="$1"
  [[ -n "$session" ]] || return 1

  local port=""
  port="$(tmux show-options -qv -t "$session" @opencode_port 2>/dev/null)"
  if [[ "$port" == <-> ]]; then
    printf '%s\n' "$port"
    return 0
  fi

  local env_line=""
  env_line="$(tmux show-environment -t "$session" OPENCODE_PORT 2>/dev/null)"
  if [[ "$env_line" == OPENCODE_PORT=* ]]; then
    port="${env_line#OPENCODE_PORT=}"
    if [[ "$port" == <-> ]]; then
      printf '%s\n' "$port"
      return 0
    fi
  fi

  return 1
}

# Only stamp port metadata on the current tmux session when a server
# is actually listening on that port.  Prevents the interactive session
# from appearing in opencode-list alongside the real server session.
if [[ -n "$TMUX" ]]; then
  current_session="$(_opencode-session)"
  if [[ -n "$current_session" ]] && lsof -nP -iTCP:"$OPENCODE_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    tmux set-option -q -t "$current_session" @opencode_port "$OPENCODE_PORT"
    tmux set-environment -t "$current_session" OPENCODE_PORT "$OPENCODE_PORT"
  fi
fi

# opencode-export
# args: [port] [session]
# exports OPENCODE_PORT in shell and tmux session, then starts/attaches opencode on that port.
opencode-export() {
  emulate -L zsh
  setopt localoptions noxtrace

  local port="${1:-${OPENCODE_PORT:-4100}}"
  local session="${2:-$(_opencode-session 2>/dev/null)}"

  export OPENCODE_PORT="$port"

  if [[ -z "$TMUX" ]]; then
    printf 'opencode-export: not in tmux; only shell OPENCODE_PORT updated\n'
  fi

  if [[ -n "$session" ]]; then
    tmux set-option -q -t "$session" @opencode_port "$port"
    tmux set-environment -t "$session" OPENCODE_PORT "$port"
  fi

  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    printf "opencode-export: port %s already in use, attaching instead\n" "$port"
    opencode attach "http://127.0.0.1:$port"
    return
  fi

  printf "opencode-export: starting opencode on port %s\n" "$port"
  opencode -c --port "$port"
}

# opencode-list
# args: none
# lists tmux sessions that currently export an opencode port.
opencode-list() {
  emulate -L zsh
  setopt localoptions noxtrace

  if ! command -v tmux >/dev/null 2>&1; then
    printf 'opencode-list: tmux not installed\n'
    return 1
  fi

  local -a sessions
  local -a lines
  local session
  sessions=("${(@f)$(tmux list-sessions -F '#{session_name}' 2>/dev/null)}")

  for session in "${sessions[@]}"; do
    local port=""
    port="$(_opencode-port "$session" 2>/dev/null)"
    [[ -n "$port" ]] || continue
    lines+=("$(printf '%-22s :%s' "$session" "$port")")
  done

  if [[ ${#lines[@]} -eq 0 ]]; then
    printf 'opencode-list: no tmux sessions exporting opencode ports\n'
    return 0
  fi

  printf '%-22s %s\n' 'SESSION' 'PORT'
  printf '%s\n' "${lines[@]}"
}

# opencode-serve
# args: [port] [session]
# creates a detached tmux session and starts an opencode server there.
opencode-serve() {
  emulate -L zsh
  setopt localoptions noxtrace

  local port="${1:-${OPENCODE_PORT:-4100}}"
  local session="${2:-opencode-${port}}"

  if ! command -v tmux >/dev/null 2>&1; then
    printf 'opencode-serve: tmux not installed\n'
    return 1
  fi

  if [[ -z "$TMUX" ]]; then
    printf 'opencode-serve: not in tmux; creating detached tmux session\n'
  fi

  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null 2>&1; then
    printf 'opencode-serve: port %s is already in use\n' "$port"
    return 1
  fi

  if tmux has-session -t "$session" 2>/dev/null; then
    printf 'opencode-serve: session %s already exists\n' "$session"
    return 1
  fi

  tmux new-session -d -s "$session" "env OPENCODE_PORT=$port opencode -c --port $port"
  tmux set-option -q -t "$session" @opencode_port "$port"
  tmux set-environment -t "$session" OPENCODE_PORT "$port"

  sleep 0.1
  if ! tmux has-session -t "$session" 2>/dev/null; then
    printf 'opencode-serve: failed to create tmux session %s\n' "$session"
    return 1
  fi

  printf 'opencode-serve: started %s on port %s\n' "$session" "$port"
}

# opencode-use
# args: [session|port]
# switches current shell/tmux session to use the selected opencode port.
opencode-use() {
  emulate -L zsh
  setopt localoptions noxtrace

  local target="$1"
  local port=""

  if [[ -z "$target" ]]; then
    target="$(_opencode-session 2>/dev/null)"
  fi

  if [[ "$target" == <-> ]]; then
    port="$target"
  else
    port="$(_opencode-port "$target" 2>/dev/null)"
  fi

  if [[ -z "$port" ]]; then
    printf 'opencode-use: could not resolve port for %s\n' "$target"
    return 1
  fi

  export OPENCODE_PORT="$port"

  if [[ -z "$TMUX" ]]; then
    printf 'opencode-use: not in tmux; updated shell OPENCODE_PORT only\n'
  else
    local current_session=""
    current_session="$(_opencode-session)"
    tmux set-option -q -t "$current_session" @opencode_port "$port"
    tmux set-environment -t "$current_session" OPENCODE_PORT "$port"
  fi

  printf 'opencode-use: OPENCODE_PORT=%s\n' "$port"
}

# opencode-append
# args: [session|port] [text...]
# appends text to a running opencode server prompt. reads stdin when no text args are given.
opencode-append() {
  emulate -L zsh
  setopt localoptions noxtrace

  local target="$1"
  shift || true

  local port=""
  local text=""

  if [[ "$target" == <-> ]]; then
    port="$target"
  elif [[ -n "$target" ]]; then
    port="$(_opencode-port "$target" 2>/dev/null)"
  else
    port="${OPENCODE_PORT:-4100}"
  fi

  if [[ -z "$port" ]]; then
    printf 'opencode-append: unable to resolve target server\n'
    return 1
  fi

  if [[ $# -gt 0 ]]; then
    text="$*"
  else
    text="$(cat)"
  fi

  if [[ -z "$text" ]]; then
    printf 'opencode-append: no text to append\n'
    return 1
  fi

  local payload=""
  payload="$(TEXT="$text" python3 - <<'PY'
import json
import os

print(json.dumps({
    "type": "tui.prompt.append",
    "properties": {"text": os.environ.get("TEXT", "")},
}))
PY
)"

  if curl -fsS -X POST "http://127.0.0.1:${port}/tui/publish" -H 'Content-Type: application/json' --data "$payload" >/dev/null; then
    printf 'opencode-append: appended prompt text to :%s\n' "$port"
  else
    printf 'opencode-append: failed to append to :%s\n' "$port"
    return 1
  fi
}

opencode-stop() {
  emulate -L zsh
  setopt localoptions noxtrace

  local port="${1:-${OPENCODE_PORT:-4100}}"
  local pid=""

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
    local current_session=""
    current_session="$(_opencode-session)"
    tmux set-option -q -t "$current_session" @opencode_port ""
    tmux set-environment -r -t "$current_session" OPENCODE_PORT 2>/dev/null || true
  fi
}

# opencode-tap
# args: <port>
# opens the tmux pane running opencode for the given exported port.
# inside tmux, joins that pane into the current window as a split.
# outside tmux, attaches directly to the owning tmux session.
opencode-tap() {
  emulate -L zsh
  setopt localoptions noxtrace

  local port="$1"
  if [[ -z "$port" ]] || [[ "$port" != <-> ]]; then
    printf 'opencode-tap: usage: opencode-tap <port>\n'
    return 1
  fi

  if ! command -v tmux >/dev/null 2>&1; then
    printf 'opencode-tap: tmux not installed\n'
    return 1
  fi

  local -a sessions
  local session=""
  local fallback=""
  local s=""
  local p=""
  local cmd=""

  sessions=("${(@f)$(tmux list-sessions -F '#{session_name}' 2>/dev/null)}")
  for s in "${sessions[@]}"; do
    p="$(_opencode-port "$s" 2>/dev/null)"
    [[ "$p" == "$port" ]] || continue

    [[ -n "$fallback" ]] || fallback="$s"

    local -a pane_cmds
    pane_cmds=("${(@f)$(tmux list-panes -t "$s" -F '#{pane_current_command}' 2>/dev/null)}")
    for cmd in "${pane_cmds[@]}"; do
      if [[ "$cmd" == "opencode" ]]; then
        session="$s"
        break
      fi
    done

    [[ -n "$session" ]] && break
  done

  session="${session:-$fallback}"
  if [[ -z "$session" ]]; then
    printf 'opencode-tap: no tmux session found exporting port %s\n' "$port"
    return 1
  fi

  local -a pane_lines
  local source_pane=""
  local line=""
  local pane_id=""
  local pane_cmd=""
  pane_lines=("${(@f)$(tmux list-panes -t "$session" -F '#{pane_id}	#{pane_current_command}' 2>/dev/null)}")

  for line in "${pane_lines[@]}"; do
    pane_id="${line%%$'\t'*}"
    pane_cmd="${line#*$'\t'}"
    [[ -n "$source_pane" ]] || source_pane="$pane_id"
    if [[ "$pane_cmd" == "opencode" ]]; then
      source_pane="$pane_id"
      break
    fi
  done

  if [[ -z "$source_pane" ]]; then
    printf 'opencode-tap: session %s has no panes to tap\n' "$session"
    return 1
  fi

  if [[ -n "$TMUX" ]]; then
    local current_pane=""
    local current_session=""

    current_pane="$(tmux display-message -p '#{pane_id}')"
    current_session="$(_opencode-session 2>/dev/null)"

    if [[ "$session" == "$current_session" ]]; then
      tmux select-pane -t "$source_pane"
    else
      if ! tmux join-pane -h -s "$source_pane" -t "$current_pane"; then
        printf 'opencode-tap: failed to join pane from session %s\n' "$session"
        return 1
      fi
    fi

    export OPENCODE_PORT="$port"
    if [[ -n "$current_session" ]]; then
      tmux set-option -q -t "$current_session" @opencode_port "$port"
      tmux set-environment -t "$current_session" OPENCODE_PORT "$port"
    fi

    printf 'opencode-tap: opened %s (:%s) in current tmux window\n' "$session" "$port"
  else
    tmux attach-session -t "$session"
  fi
}

alias opencode-down='opencode-stop'
alias opencode-new='opencode-serve'
alias opencode-servers='opencode-list'
alias opencode-switch='opencode-use'

# bun completions
[ -s "/Users/dvoicu/.bun/_bun" ] && source "/Users/dvoicu/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
