# dotfiles

Dotfiles lintas perangkat (Linux/Armbian dan Windows), native script dan config saja. Satu cabang `main` sebagai sumber utama. Tidak memakai chezmoi.

## Struktur

```
.
├── install.sh                  # installer Linux, pilih nomor interaktif
├── install.ps1                 # installer Windows (skeleton)
├── config/
│   ├── nvim/                   # LazyVim
│   ├── opencode/
│   ├── wezterm/wezterm.lua
│   ├── starship.toml
│   ├── lazygit/config.yml
│   └── git/config
├── scripts/
│   ├── linux/                  # update-lazygit, update-nvim
│   ├── windows/                # helper PowerShell
│   └── termux/
├── env/                        # SOPS + age, loader shell/PowerShell
├── windows/
│   ├── scoop.json              # daftar paket Scoop per komponen
│   ├── terminal/settings.json
│   └── powershell/profile.ps1
├── fonts/                      # downloader Nerd Font
├── termux/                     # setup opsional Termux
└── extras/
    ├── php/
    ├── apache/
    ├── mariadb/
    └── vscode/
```

## Instal

Linux/Armbian:
```bash
./install.sh                         # pilih nomor interaktif
./install.sh base nvim opencode env  # pilih komponen lewat argumen
./install.sh --full                  # semua komponen + paket
```

Windows (PowerShell): masih skeleton. Script Windows berisi komentar TODO untuk dilanjutkan agent di mesin Windows:
```powershell
.\install.ps1
```

Komponen:
1. `base` — git, starship, lazygit
2. `wezterm` — WezTerm + font Nerd Font
3. `nvim` — Neovim (LazyVim)
4. `opencode` — OpenCode
5. `scripts` — helper scripts
6. `env` — SOPS + age
7. `vscode` — extras VSCode
8. `php` — extras PHP
9. `apache` — extras Apache
10. `mariadb` — extras MariaDB

Menu interaktif menerima nomor dipisah koma, misal `1,3,5`, `a` untuk semua, Enter untuk batal.

Installer hanya menyentuh komponen yang dipilih. Target lama dibackup ke `~/.dotfiles-backup/<timestamp>/`. Paket aplikasi ditanyakan sekali dalam bentuk ringkasan. Default menu kosong supaya aman di PC kantor.

Linux: Neovim diunduh dari tarball resmi ke `~/.local/opt/nvim` dan symlink ke `~/.local/bin/nvim`. Helper dipasang ke `~/.local/bin`. Installer tidak menjalankan `sudo` kecuali kamu menyetujui prompt paket apt.

Windows: skeleton tersedia. Paket Scoop direncanakan dari `windows/scoop.json`. Target Neovim nanti `%LOCALAPPDATA%\nvim`. Implementasi dan verifikasi dilakukan dari mesin Windows.

## Helper

- `scripts/linux/update-lazygit`: unduh rilis terbaru Linux x86_64/arm64 ke `~/.local/bin/lazygit`.
- `scripts/linux/update-nvim`: unduh Neovim resmi x86_64/arm64 ke `~/.local/opt/nvim`, symlink `~/.local/bin/nvim`.
- `scripts/windows/update-scoop.ps1`: `scoop update` lalu update semua aplikasi.
- `update-lazygit` / `update-nvim` tersedia di PATH setelah komponen `scripts` dipilih.

## Font

Daftar font ada di `fonts/fonts.list` (default `JetBrainsMono`). Script mengunduh zip Nerd Font dari GitHub release tanpa compile.

- Linux: `fonts/install.sh` memasang ke `~/.local/share/fonts/NerdFonts`.
- Windows: `fonts/install.ps1` memasang ke `%LOCALAPPDATA%\Microsoft\Windows\Fonts` dan mendaftarkan font di registry user.

File font tidak disimpan di repo.

## Env (SOPS + age)

1. Buat key age. Simpan private key di luar repo.
2. Isi public key di `env/.sops.yaml` (ganti `REPLACE_WITH_AGE_PUBLIC_KEY`).
3. Salin `env/secrets.example.env` menjadi `env/secrets.env`, isi nilai rahasia.
4. Enkripsi:
   ```bash
   sops -e -i env/secrets.env
   ```
5. Muat ke shell:
   ```bash
   source env/load.sh
   ```
   atau di PowerShell:
   ```powershell
   . .\env\load.ps1
   ```

Private key tidak pernah masuk repo. `secrets.env` yang di-commit harus versi terenkripsi SOPS.

## Extras

Semua extras tidak dipasang oleh install inti kecuali komponennya dipilih.

### PHP, Apache, MariaDB

Windows memakai folder versi di home + junction:
```
~/.php/8.1/              # binary patch 8.1 terbaru
~/.php/8.2/
~/.php/php -> 8.1        # versi aktif
~/.php/config/php.ini    # config bersama dulu

~/.apache/2.4/
~/.apache/apache -> 2.4
~/.apache/config/httpd.conf

~/.mariadb/10.11/
~/.mariadb/mariadb -> 10.11
~/.mariadb/config/my.ini
~/.mariadb/data/
```

Script Windows masih skeleton TODO. Rencana nama script:
```powershell
.\extras\php\windows\update-php.ps1 8.1
.\extras\php\windows\use-php.ps1 8.1
.\extras\apache\windows\update-apache.ps1 -Url <zip-url>
.\extras\apache\windows\use-apache.ps1 2.4
.\extras\mariadb\windows\update-mariadb.ps1 -Url <zip-url>
.\extras\mariadb\windows\use-mariadb.ps1 10.11
```

Apache + PHP module (Thread Safe x64):
```apache
LoadModule php_module "C:/Users/<user>/.php/php/php8apache2_4.dll"
AddType application/x-httpd-php .php
PHPIniDir "C:/Users/<user>/.php/config"
DirectoryIndex index.php index.html
```

Linux/Termux menyediakan script opsional `extras/<stack>/linux/setup.sh` dan `extras/<stack>/termux/setup.sh`.

### VSCode

`extras/vscode/settings.default.json` dan `settings.parsinta.json` dari branch lama. Komponen `vscode` menyalin `settings.default.json` ke config VSCode user dengan backup.

## Termux (opsional)

Jalankan manual:
```bash
./termux/setup.sh
```
Script memasang paket dasar, symlink config nvim/opencode, dan menyalin config sshd.

## Status draft

- Config inti berhasil disusun dari mesin Linux aktif.
- Bagian yang diverifikasi sekarang hanya Linux/mesin ini.
- Script Windows sengaja dibuat skeleton berkomentar (`TODO(windows)`) agar dilanjutkan agent di mesin Windows.
- Config Windows (`windows/scoop.json`, Terminal settings, PowerShell profile) tetap disimpan.
- Apache/MariaDB updater nanti menerima `-Url` atau `-ZipPath`; sumber rilis resmi dipastikan saat verifikasi Windows.
- File lama Docker Nextcloud, Termux branch lama, dan VSCode branch lama tidak dipindahkan ke base.
