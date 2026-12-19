#!/bin/zsh
#
# Installs rustup if it's missing, then the agent's pinned toolchain and
# targets (agent/rust-toolchain.toml).

set -euo pipefail

if ! command -v rustup >/dev/null; then
  if [[ ! -f "$HOME/.cargo/env" ]]; then
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
      sh -s -- -y --profile minimal --default-toolchain none --no-modify-path
  fi
  source "$HOME/.cargo/env"
fi

cd "${0:a:h}/../agent"
rustup toolchain install --no-self-update
