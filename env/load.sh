#!/usr/bin/env bash
# Source this file: source env/load.sh [path/to/secrets.env]
_dotfiles_env_dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
_dotfiles_secrets="${1:-$_dotfiles_env_dir/secrets.env}"

if [ ! -f "$_dotfiles_secrets" ]; then
  echo "Secrets file not found: $_dotfiles_secrets" >&2
  unset _dotfiles_env_dir _dotfiles_secrets
  return 1 2>/dev/null || exit 1
fi
command -v sops >/dev/null || {
  echo "sops not installed." >&2
  unset _dotfiles_env_dir _dotfiles_secrets
  return 1 2>/dev/null || exit 1
}

while IFS= read -r _line; do
  if [[ "$_line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
    _key="${BASH_REMATCH[2]}"
    _val="${BASH_REMATCH[3]}"
    _val="${_val%$'\r'}"
    if [[ "$_val" =~ ^\".*\"$ ]]; then _val="${_val:1:${#_val}-2}"; fi
    if [[ "$_val" =~ ^\'.*\'$ ]]; then _val="${_val:1:${#_val}-2}"; fi
    export "$_key=$_val"
  fi
done < <(sops -d --input-type dotenv --output-type dotenv "$_dotfiles_secrets")
unset _dotfiles_env_dir _dotfiles_secrets _line _key _val
