#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dest_root="${HOME}/.local/share/fonts/NerdFonts"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

command -v curl >/dev/null || { echo "curl belum terpasang." >&2; exit 1; }
command -v unzip >/dev/null || { echo "unzip belum terpasang." >&2; exit 1; }

while IFS= read -r name; do
  name="${name%%#*}"
  name="$(echo "$name" | xargs)"
  [ -z "$name" ] && continue
  asset="$name"
  case "$name" in
    BitstromWera) asset="BitstreamVeraSansMono" ;;
  esac
  echo "Mengunduh font ${name}..."
  url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${asset}.zip"
  curl -fsSL -o "$tmp/${asset}.zip" "$url"
  rm -rf "$dest_root/$name"
  mkdir -p "$dest_root/$name"
  unzip -qo "$tmp/${asset}.zip" -d "$dest_root/$name"
done < "$root/fonts.list"

if command -v fc-cache >/dev/null; then
  fc-cache -f "$dest_root" >/dev/null 2>&1 || true
fi
echo "Font selesai dipasang di $dest_root."
