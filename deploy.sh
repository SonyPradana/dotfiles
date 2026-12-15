#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
KEYS=(nvim opencode scripts env)
ORDER=(lazyvim nvim opencode scripts env)
LABELS=(
  "Neovim (LazyVim)"
  "OpenCode"
  "Helper scripts"
  "Env SOPS + age"
)
declare -A SELECTED=()

usage() {
  cat <<USAGE
Pemakaian: ./deploy.sh [komponen...] [--full] [--lazyvim]
Komponen: ${KEYS[*]}
--lazyvim: copy config LazyVim ke ~/.config/nvim (backup dulu), mirip cara official.
Script ini hanya memasang/update config. Untuk memasang paket, jalankan ./install.sh.
Tanpa argumen: pilih nomor komponen secara interaktif.
USAGE
}

is_component() {
  local key="$1" k
  for k in "${KEYS[@]}"; do [ "$k" = "$key" ] && return 0; done
  return 1
}

interactive_menu() {
  local i k input token valid n=${#KEYS[@]}
  local -a tokens
  while true; do
    printf '\nPilih komponen yang confignya dipasang:\n\n' >&2
    for ((i = 0; i < n; i++)); do
      printf '  %d) %s\n' "$((i + 1))" "${LABELS[$i]}" >&2
    done
    printf '\nNomor (pisahkan koma, contoh 1,3,5), a = semua, Enter = batal: ' >&2
    IFS= read -r input || input=""
    input="${input//[[:space:]]/}"
    if [ -z "$input" ]; then return 0; fi
    if [ "$input" = "a" ] || [ "$input" = "A" ]; then
      for k in "${KEYS[@]}"; do SELECTED[$k]=1; done
      return 0
    fi
    valid=1
    IFS=',' read -ra tokens <<< "$input"
    for token in "${tokens[@]}"; do
      if ! [[ "$token" =~ ^[0-9]+$ ]] || [ "$token" -lt 1 ] || [ "$token" -gt "$n" ]; then
        echo "Pilihan tidak valid: '$token'. Masukkan angka 1-$n." >&2
        valid=0
        break
      fi
    done
    if [ "$valid" -eq 1 ]; then
      for token in "${tokens[@]}"; do SELECTED["${KEYS[$((token - 1))]}"]=1; done
      return 0
    fi
    for k in "${KEYS[@]}"; do SELECTED[$k]=0; done
  done
}

backup_path() {
  local dst="$1"
  local rel="${dst#"$HOME"/}"
  mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
  mv "$dst" "$BACKUP_DIR/$rel"
}

deploy_link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return 0; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    backup_path "$dst"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
}

deploy_copy_dir() {
  local src="$1" dst="$2"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    backup_path "$dst"
  fi
  mkdir -p "$dst"
  cp -a "$src/." "$dst/"
}

deploy_scripts() {
  local f
  mkdir -p "$HOME/.local/bin"
  for f in "$ROOT"/scripts/linux/*; do
    [ -f "$f" ] || continue
    [ "$(basename "$f")" = "README.md" ] && continue
    [ -x "$f" ] || chmod +x "$f"
    deploy_link "$f" "$HOME/.local/bin/$(basename "$f")"
  done
}

ensure_local_bin_path() {
  local rc="$HOME/.bashrc"
  local marker="# dotfiles: ensure ~/.local/bin in PATH"
  if [ -f "$rc" ] && grep -qF "$marker" "$rc"; then return 0; fi
  mkdir -p "$HOME"
  if [ -e "$rc" ]; then
    local rel="${rc#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    cp -p "$rc" "$BACKUP_DIR/$rel"
  fi
  cat >> "$rc" <<'EOF'

# dotfiles: ensure ~/.local/bin in PATH
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
EOF
}

FULL=0
LAZYVIM=0
ARGS=()
for arg in "$@"; do
  case "$arg" in
    --full) FULL=1 ;;
    --lazyvim) LAZYVIM=1 ;;
    -h|--help) usage; exit 0 ;;
    *) is_component "$arg" || { echo "Komponen tidak dikenal: $arg" >&2; usage >&2; exit 1; }; ARGS+=("$arg") ;;
  esac
done

if [ "$FULL" -eq 1 ]; then
  for k in "${KEYS[@]}"; do SELECTED[$k]=1; done
elif [ "${#ARGS[@]}" -gt 0 ]; then
  for k in "${ARGS[@]}"; do SELECTED[$k]=1; done
elif [ "$LAZYVIM" -eq 0 ]; then
  if [ ! -t 0 ]; then
    echo "stdin bukan terminal. Berikan komponen lewat argumen atau --full." >&2
    exit 1
  fi
  interactive_menu
fi
if [ "$LAZYVIM" -eq 1 ]; then
  SELECTED[lazyvim]=1
  SELECTED[nvim]=0
fi

chosen=()
for k in "${ORDER[@]}"; do [ "${SELECTED[$k]:-0}" = "1" ] && chosen+=("$k"); done
if [ "${#chosen[@]}" -eq 0 ]; then echo "Tidak ada komponen dipilih."; exit 0; fi

for k in "${chosen[@]}"; do
  case "$k" in
    lazyvim)
      ensure_local_bin_path
      deploy_copy_dir "$ROOT/config/nvim" "$HOME/.config/nvim"
      if ! command -v nvim >/dev/null 2>&1; then
        echo "Peringatan: Neovim belum terpasang. Jalankan ./install.sh --lazyvim." >&2
      fi
      if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
        deploy_link "$(command -v fdfind)" "$HOME/.local/bin/fd"
      fi
      ;;
    nvim)
      ensure_local_bin_path
      deploy_link "$ROOT/config/nvim" "$HOME/.config/nvim"
      if ! command -v nvim >/dev/null 2>&1; then
        echo "Peringatan: Neovim belum terpasang. Jalankan ./install.sh nvim." >&2
      fi
      if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
        deploy_link "$(command -v fdfind)" "$HOME/.local/bin/fd"
      fi
      ;;
    opencode)
      deploy_link "$ROOT/config/opencode" "$HOME/.config/opencode"
      ;;
    scripts)
      ensure_local_bin_path
      deploy_scripts
      ;;
    env)
      ensure_local_bin_path
      mkdir -p "$HOME/.config/sops/age"
      deploy_link "$ROOT/env/load.sh" "$HOME/.local/bin/dotfiles-env"
      echo "Isi env/.sops.yaml dengan public key age, lalu source ~/.local/bin/dotfiles-env [app]."
      ;;
  esac
done

if [ -d "$BACKUP_DIR" ]; then
  echo "Backup config lama: $BACKUP_DIR"
fi
echo "Selesai deploy config: ${chosen[*]}"
