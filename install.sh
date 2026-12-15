#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEYS=(base nvim opencode scripts env)
LABELS=(
  "Paket dasar (git, curl)"
  "Neovim + dependensi"
  "OpenCode"
  "Helper scripts"
  "Env SOPS + age"
)
declare -A SELECTED=()
declare -A APT_PACKAGES=(
  [base]="git curl"
  [nvim]="git curl tar ripgrep fd-find fzf"
  [scripts]="git curl tar"
  [env]="age"
)

usage() {
  cat <<USAGE
Pemakaian: ./install.sh [komponen...] [--full]
Komponen: ${KEYS[*]}
Script ini hanya memasang paket/aplikasi. Untuk memasang config, jalankan ./deploy.sh.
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
    printf '\nPilih komponen yang paketnya dipasang:\n\n' >&2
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
apt_list="$(echo "$apt_list" | tr ' ' '\n' | awk 'NF && !seen[$0]++' | xargs)"
install_pkgs=0
if [ -n "$apt_list" ]; then
  if [ "$FULL" -eq 1 ]; then
    install_pkgs=1
  elif [ -t 0 ]; then
    read -r -p "Install paket via apt: $apt_list? (y/N) " ans || true
    [[ "$ans" =~ ^[Yy]$ ]] && install_pkgs=1
  else
    echo "Paket apt tidak dipasang (non-interaktif): $apt_list" >&2
  fi
fi
if [ "$install_pkgs" -eq 1 ]; then
  sudo apt-get update
  # shellcheck disable=SC2086
  sudo apt-get install -y $apt_list
fi

for k in "${chosen[@]}"; do
  case "$k" in
    nvim)
      if ! command -v nvim >/dev/null 2>&1; then
        "$ROOT/scripts/linux/update-nvim" || echo "Peringatan: Neovim belum terpasang." >&2
      fi
      ;;
  esac
done

echo "Selesai pasang paket: ${chosen[*]}"
deploy_chosen=()
for k in "${chosen[@]}"; do [ "$k" = "base" ] || deploy_chosen+=("$k"); done
if [ "${#deploy_chosen[@]}" -gt 0 ]; then
  echo "Lanjut deploy config: ./deploy.sh ${deploy_chosen[*]}"
else
  echo "Selesai paket dasar. Tidak ada config yang perlu dideploy untuk komponen ini."
fi
