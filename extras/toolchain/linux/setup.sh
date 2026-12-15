#!/usr/bin/env bash
set -euo pipefail

if ! command -v rustc >/dev/null 2>&1 || ! command -v cargo >/dev/null 2>&1; then
  command -v curl >/dev/null 2>&1 || { echo "curl belum terpasang." >&2; exit 1; }
  echo "Memasang Rust lewat rustup (user-local)..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
  if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck disable=SC1091
    . "$HOME/.cargo/env"
  fi
else
  echo "Rust sudah ada: $(rustc --version)"
fi

if ! command -v gcc >/dev/null 2>&1 || ! command -v make >/dev/null 2>&1; then
  sudo_cmd=()
  if [ "$(id -u)" -ne 0 ]; then
    sudo_cmd=(sudo)
  fi
  "${sudo_cmd[@]}" apt-get update
  "${sudo_cmd[@]}" apt-get install -y gcc make
else
  echo "C compiler sudah ada: $(gcc --version | head -n1)"
fi

if command -v tree-sitter >/dev/null 2>&1; then
  echo "tree-sitter CLI sudah ada: $(tree-sitter --version)"
else
  echo "tree-sitter CLI belum ada. Install manual bila perlu compile parser."
fi

echo "Toolchain selesai. Default tetap pakai prebuilt parser."
