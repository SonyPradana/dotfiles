#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
KEYS=(base wezterm nvim opencode scripts env vscode php apache mariadb)
LABELS=(
  "Config dasar (git, starship, lazygit)"
  "WezTerm + font Nerd Font"
  "Neovim (LazyVim)"
  "OpenCode"
  "Helper scripts"
  "Env SOPS + age"
  "Extras VSCode"
  "Extras PHP"
  "Extras Apache"
  "Extras MariaDB"
)
declare -A SELECTED=()
declare -A APT_PACKAGES=(
  [base]="git curl"
  [wezterm]="unzip fontconfig"
  [nvim]="git curl tar ripgrep fd-find fzf"
  [scripts]="git curl tar"
  [env]="age"
  [php]="php-cli php-mysql composer"
  [apache]="apache2"
  [mariadb]="mariadb-server"
)

usage() {
  cat <<USAGE
Pemakaian: ./install.sh [komponen...] [--full]
Komponen: ${KEYS[*]}
Tanpa argumen: menu checkbox interaktif.
USAGE
}

is_component() {
  local key="$1" k
  for k in "${KEYS[@]}"; do [ "$k" = "$key" ] && return 0; done
  return 1
}

interactive_menu() {
  local idx=0 key esc seq i k all n=${#KEYS[@]} pointer mark
  while true; do
    printf '\033[H\033[2J' >&2
    printf 'Pilih komponen (panah atas/bawah, Space, a semua, Enter pasang, q batal)\n\n' >&2
    for ((i = 0; i < n; i++)); do
      mark="[ ]"
      [ "${SELECTED[${KEYS[$i]}]:-0}" = "1" ] && mark="[x]"
      pointer="  "
      [ "$i" -eq "$idx" ] && pointer="> "
      printf '%s%s %s\n' "$pointer" "$mark" "${LABELS[$i]}" >&2
    done
    IFS= read -rsn1 key
    case "$key" in
      $'\x1b')
        IFS= read -rsn1 -t 0.05 esc || true
        if [ "$esc" = "[" ]; then
          IFS= read -rsn1 -t 0.05 seq || true
          case "$seq" in
            A) idx=$(((idx - 1 + n) % n)) ;;
            B) idx=$(((idx + 1) % n)) ;;
          esac
        fi
        ;;
      ' ')
        k="${KEYS[$idx]}"
        if [ "${SELECTED[$k]:-0}" = "1" ]; then SELECTED[$k]=0; else SELECTED[$k]=1; fi
        ;;
      a|A)
        all=1
        for k in "${KEYS[@]}"; do [ "${SELECTED[$k]:-0}" = "1" ] || all=0; done
        for k in "${KEYS[@]}"; do
          if [ "$all" -eq 1 ]; then SELECTED[$k]=0; else SELECTED[$k]=1; fi
        done
        ;;
      ''|$'\n'|$'\r') break ;;
      q|Q) echo "Dibatalkan." >&2; exit 0 ;;
    esac
  done
}

deploy_link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then return 0; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local rel="${dst#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dst" "$BACKUP_DIR/$rel"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
}

deploy_copy() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    local rel="${dst#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dst" "$BACKUP_DIR/$rel"
  elif [ -e "$dst" ]; then
    if cmp -s "$src" "$dst"; then return 0; fi
    local rel="${dst#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dst" "$BACKUP_DIR/$rel"
  fi
  cp "$src" "$dst"
}

deploy_scripts() {
  local f
  mkdir -p "$HOME/.local/bin"
  for f in "$ROOT"/scripts/linux/*; do
    [ -f "$f" ] || continue
    [ "$(basename "$f")" = "README.md" ] && continue
    chmod +x "$f"
    deploy_link "$f" "$HOME/.local/bin/$(basename "$f")"
  done
}

FULL=0
ARGS=()
for arg in "$@"; do
  case "$arg" in
    --full) FULL=1 ;;
    -h|--help) usage; exit 0 ;;
    *) is_component "$arg" || { echo "Komponen tidak dikenal: $arg" >&2; usage >&2; exit 1; }; ARGS+=("$arg") ;;
  esac
done

if [ "$FULL" -eq 1 ]; then
  for k in "${KEYS[@]}"; do SELECTED[$k]=1; done
elif [ "${#ARGS[@]}" -gt 0 ]; then
  for k in "${ARGS[@]}"; do SELECTED[$k]=1; done
else
  if [ ! -t 0 ]; then
    echo "stdin bukan terminal. Berikan komponen lewat argumen atau --full." >&2
    exit 1
  fi
  interactive_menu
fi

chosen=()
for k in "${KEYS[@]}"; do [ "${SELECTED[$k]:-0}" = "1" ] && chosen+=("$k"); done
if [ "${#chosen[@]}" -eq 0 ]; then echo "Tidak ada komponen dipilih."; exit 0; fi

apt_list=""
for k in "${chosen[@]}"; do
  if [ -n "${APT_PACKAGES[$k]:-}" ]; then apt_list="$apt_list ${APT_PACKAGES[$k]}"; fi
done
apt_list="$(echo "$apt_list" | xargs)"
install_pkgs=0
if [ -n "$apt_list" ]; then
  if [ "$FULL" -eq 1 ]; then
    install_pkgs=1
  elif [ -t 0 ]; then
    read -r -p "Install paket via apt: $apt_list? (y/N) " ans || true
    [[ "$ans" =~ ^[Yy]$ ]] && install_pkgs=1
  fi
fi
if [ "$install_pkgs" -eq 1 ]; then
  sudo apt-get update
  # shellcheck disable=SC2086
  sudo apt-get install -y $apt_list
fi

for k in "${chosen[@]}"; do
  case "$k" in
    base)
      deploy_link "$ROOT/config/git/config" "$HOME/.gitconfig"
      deploy_link "$ROOT/config/starship.toml" "$HOME/.config/starship.toml"
      deploy_link "$ROOT/config/lazygit/config.yml" "$HOME/.config/lazygit/config.yml"
      ;;
    wezterm)
      deploy_link "$ROOT/config/wezterm" "$HOME/.config/wezterm"
      "$ROOT/fonts/install.sh" || echo "Peringatan: font gagal dipasang. Jalankan ulang fonts/install.sh." >&2
      ;;
    nvim)
      deploy_link "$ROOT/config/nvim" "$HOME/.config/nvim"
      if ! command -v nvim >/dev/null 2>&1; then
        "$ROOT/scripts/linux/update-nvim" || echo "Peringatan: Neovim belum terpasang." >&2
      fi
      if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
        mkdir -p "$HOME/.local/bin"
        ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd"
      fi
      ;;
    opencode)
      deploy_link "$ROOT/config/opencode" "$HOME/.config/opencode"
      ;;
    scripts)
      deploy_scripts
      ;;
    env)
      mkdir -p "$HOME/.config/sops/age"
      deploy_link "$ROOT/env/load.sh" "$HOME/.local/bin/dotfiles-env"
      echo "Isi env/.sops.yaml dengan public key age, lalu source ~/.local/bin/dotfiles-env."
      ;;
    vscode)
      deploy_copy "$ROOT/extras/vscode/settings.default.json" "$HOME/.config/Code/User/settings.json"
      ;;
    php)
      deploy_link "$ROOT/extras/php/config/php.ini" "$HOME/.php/config/php.ini"
      ;;
    apache)
      deploy_link "$ROOT/extras/apache/config/httpd.conf" "$HOME/.apache/config/httpd.conf"
      ;;
    mariadb)
      deploy_link "$ROOT/extras/mariadb/config/my.ini" "$HOME/.mariadb/config/my.ini"
      mkdir -p "$HOME/.mariadb/data"
      ;;
  esac
done

if [ -d "$BACKUP_DIR" ]; then
  echo "Backup config lama: $BACKUP_DIR"
fi
echo "Selesai: ${chosen[*]}"
