#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
pkg update -y
pkg upgrade -y
pkg install -y git neovim nodejs-lts lazygit fd ripgrep fzf gh openssh

mkdir -p "$HOME/.config" "$HOME/.ssh"
ln -sfn "$root/config/nvim" "$HOME/.config/nvim"
ln -sfn "$root/config/opencode" "$HOME/.config/opencode"
cp "$root/termux/config/sshd_config" "$HOME/.ssh/sshd_config"
ssh-keygen -A || true

echo "Termux base selesai. Jalankan sshd manual bila perlu: sshd -f ~/.ssh/sshd_config"
