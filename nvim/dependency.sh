
set -euo pipefail

OS_NAME="$(uname -s)"

install_if_missing_brew() {
  local pkg="$1"
  if ! brew list --formula "${pkg}" >/dev/null 2>&1; then
    echo "Installing ${pkg}..."
    brew install "${pkg}"
  else
    echo "${pkg} already installed."
  fi
}

install_if_missing_apt() {
  local pkg="$1"
  if ! dpkg -s "${pkg}" >/dev/null 2>&1; then
    echo "Installing ${pkg}..."
    sudo apt-get install -y "${pkg}"
  else
    echo "${pkg} already installed."
  fi
}

install_if_missing_dnf() {
  local pkg="$1"
  if ! rpm -q "${pkg}" >/dev/null 2>&1; then
    echo "Installing ${pkg}..."
    sudo dnf install -y "${pkg}"
  else
    echo "${pkg} already installed."
  fi
}

install_if_missing_pacman() {
  local pkg="$1"
  if ! pacman -Qi "${pkg}" >/dev/null 2>&1; then
    echo "Installing ${pkg}..."
    sudo pacman -S --noconfirm "${pkg}"
  else
    echo "${pkg} already installed."
  fi
}

if [[ "${OS_NAME}" == "Darwin" ]]; then
  if ! command -v brew >/dev/null 2>&1; then
    echo "Homebrew is required. Install from https://brew.sh and re-run."
    exit 1
  fi

  if ! xcode-select -p >/dev/null 2>&1; then
    echo "Installing Xcode Command Line Tools (needed for make/cc)..."
    xcode-select --install || true
    echo "Re-run this script after the install completes."
    exit 0
  fi

  echo "Installing core dependencies (macOS)..."
  install_if_missing_brew git
  install_if_missing_brew curl
  install_if_missing_brew tree-sitter
  install_if_missing_brew tmux
  install_if_missing_brew lua-language-server
  install_if_missing_brew rustup
  install_if_missing_brew wget
  install_if_missing_brew unzip
elif [[ "${OS_NAME}" == "Linux" ]]; then
  if command -v apt-get >/dev/null 2>&1; then
    echo "Installing core dependencies (apt)..."
    sudo apt-get update
    install_if_missing_apt git
    install_if_missing_apt curl
    install_if_missing_apt tree-sitter
    install_if_missing_apt tmux
    install_if_missing_apt lua-language-server
    install_if_missing_apt wget
    install_if_missing_apt unzip
  elif command -v dnf >/dev/null 2>&1; then
    echo "Installing core dependencies (dnf)..."
    install_if_missing_dnf git
    install_if_missing_dnf curl
    install_if_missing_dnf tree-sitter
    install_if_missing_dnf tmux
    install_if_missing_dnf lua-language-server
    install_if_missing_dnf wget
    install_if_missing_dnf unzip
  elif command -v pacman >/dev/null 2>&1; then
    echo "Installing core dependencies (pacman)..."
    install_if_missing_pacman git
    install_if_missing_pacman curl
    install_if_missing_pacman tree-sitter
    install_if_missing_pacman tmux
    install_if_missing_pacman lua-language-server
    install_if_missing_pacman wget
    install_if_missing_pacman unzip
  else
    echo "No supported Linux package manager found (apt, dnf, pacman)."
    exit 1
  fi

  if ! command -v cargo >/dev/null 2>&1; then
    echo "Installing rustup (for cargo)..."
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    # shellcheck disable=SC1091
    source "$HOME/.cargo/env"
  fi
else
  echo "Unsupported OS: ${OS_NAME}"
  exit 1
fi

if ! command -v cargo >/dev/null 2>&1; then
  if command -v rustup-init >/dev/null 2>&1; then
    echo "Initializing rustup (for cargo)..."
    rustup-init -y
    # shellcheck disable=SC1091
    source "$HOME/.cargo/env"
  fi
fi

if ! command -v ty >/dev/null 2>&1; then
  echo "Python LSP 'ty' not found."
  echo "If brew provides it, run: brew install ty"
  echo "Otherwise install it via your preferred method and ensure it is on PATH."
fi

if ! command -v delta >/dev/null 2>&1; then
  echo "git-delta not found."
  echo "resolve.nvim uses the 'delta' binary for conflict diff previews."
  if [[ "${OS_NAME}" == "Darwin" ]]; then
    echo "Install it with: brew install git-delta"
  else
    echo "Install it via your package manager or from https://github.com/dandavison/delta"
  fi
fi

if ! command -v opencode >/dev/null 2>&1; then
  echo "opencode CLI not found."
  echo "If brew provides it, run: brew install opencode"
  echo "Otherwise install it from https://github.com/NickvanDyke/opencode.nvim"
  echo "and ensure the 'opencode' binary is on PATH."
fi

echo "Done."
