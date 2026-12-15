#!/usr/bin/env bash
set -euo pipefail

if [ "${1:-}" = "" ]; then
  echo "Pemakaian: $0 <major.minor> [paket-extension ...]" >&2
  echo "Contoh: $0 8.2" >&2
  echo "Contoh extension: $0 8.2 php8.2-mysql php8.2-mbstring" >&2
  exit 1
fi

version="$1"
shift
if ! [[ "$version" =~ ^[0-9]+\.[0-9]+$ ]]; then
  echo "Versi tidak valid: $version" >&2
  exit 1
fi

sudo_cmd=()
if [ "$(id -u)" -ne 0 ]; then
  sudo_cmd=(sudo)
fi

"${sudo_cmd[@]}" apt-get update
"${sudo_cmd[@]}" apt-get install -y lsb-release ca-certificates curl

keyring_file="$(mktemp)"
trap 'rm -f "$keyring_file"' EXIT
curl -sSLo "$keyring_file" https://packages.sury.org/debsuryorg-archive-keyring.deb
"${sudo_cmd[@]}" dpkg -i "$keyring_file"

"${sudo_cmd[@]}" tee /etc/apt/sources.list.d/php.sources > /dev/null <<EOF
Types: deb
URIs: https://packages.sury.org/php/
Suites: $(lsb_release -sc)
Components: main
Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg
EOF

"${sudo_cmd[@]}" apt-get update
"${sudo_cmd[@]}" apt-get install -y "php${version}-cli" "$@"

echo "PHP ${version} CLI terpasang."
echo "Cek versi: php${version} -v"
echo "Pilih default: sudo update-alternatives --set php /usr/bin/php${version}"
