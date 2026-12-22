#!/usr/bin/env bash
# Source this file: source env/load.sh [app ...]
# Loads env/common.env if present, then each selected env/groups/<app>.env.
_dotfiles_env_dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_dotfiles_files=()

if [ -f "$_dotfiles_env_dir/common.env" ]; then
  _dotfiles_files+=("$_dotfiles_env_dir/common.env")
fi

if [ "$#" -eq 0 ]; then
  if [ "${#_dotfiles_files[@]}" -eq 0 ]; then
    echo "Pemakaian: source env/load.sh [app ...]" >&2
    echo "Buat env/common.env atau env/groups/<app>.env dulu." >&2
    unset _dotfiles_env_dir _dotfiles_files
    return 1 2>/dev/null || exit 1
  fi
else
  for _dotfiles_app in "$@"; do
    if ! [[ "$_dotfiles_app" =~ ^[A-Za-z0-9._-]+$ ]]; then
      echo "Nama app tidak valid: $_dotfiles_app" >&2
      unset _dotfiles_env_dir _dotfiles_files _dotfiles_app
      return 1 2>/dev/null || exit 1
    fi
    _dotfiles_file="$_dotfiles_env_dir/groups/${_dotfiles_app}.env"
    if [ ! -f "$_dotfiles_file" ]; then
      echo "File env tidak ditemukan: $_dotfiles_file" >&2
      unset _dotfiles_env_dir _dotfiles_files _dotfiles_app _dotfiles_file
      return 1 2>/dev/null || exit 1
    fi
    _dotfiles_files+=("$_dotfiles_file")
  done
fi

if ! command -v sops >/dev/null 2>&1; then
  echo "sops belum terpasang." >&2
  unset _dotfiles_env_dir _dotfiles_files _dotfiles_app _dotfiles_file
  return 1 2>/dev/null || exit 1
fi

for _dotfiles_file in "${_dotfiles_files[@]}"; do
  if ! _dotfiles_decrypted="$(sops -d --input-type dotenv --output-type dotenv "$_dotfiles_file")"; then
    echo "Gagal decrypt: $_dotfiles_file" >&2
    unset _dotfiles_env_dir _dotfiles_files _dotfiles_app _dotfiles_file _dotfiles_decrypted
    return 1 2>/dev/null || exit 1
  fi
  while IFS= read -r _line; do
    if [[ "$_line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
      _key="${BASH_REMATCH[2]}"
      _val="${BASH_REMATCH[3]}"
      _val="${_val%$'\r'}"
      if [[ "$_val" =~ ^\".*\"$ ]]; then _val="${_val:1:${#_val}-2}"; fi
      if [[ "$_val" =~ ^\'.*\'$ ]]; then _val="${_val:1:${#_val}-2}"; fi
      export "$_key=$_val"
    fi
  done <<< "$_dotfiles_decrypted"
done

unset _dotfiles_env_dir _dotfiles_files _dotfiles_app _dotfiles_file _dotfiles_decrypted _line _key _val
