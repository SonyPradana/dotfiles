# dotfiles

Dotfiles lintas perangkat (Linux/Armbian dan Windows), native script dan config saja. Satu cabang `main` sebagai sumber utama. Tanpa chezmoi.

## Struktur

```text
.
├── install.sh                  # Linux: pasang paket/aplikasi
├── deploy.sh                   # Linux: pasang/update config
├── install.ps1                 # Windows: pasang paket/aplikasi (Scoop + Vite+)
├── deploy.ps1                  # Windows: pasang/update config
├── config/
│   ├── nvim/                   # LazyVim
│   ├── opencode/opencode.jsonc # config OpenCode saja
│   ├── wezterm/wezterm.lua     # config WezTerm
│   └── starship.toml           # config Starship
├── scripts/
│   ├── linux/                  # update-lazygit, update-nvim, update-tree-sitter
│   ├── windows/                # update-scoop.ps1
│   └── termux/                 # ditahan
├── env/                        # SOPS + age: common + groups
├── fonts/                      # daftar + downloader Nerd Font
├── windows/                    # Scoop, Terminal, PowerShell
├── termux/                     # ditahan dulu
└── extras/
    ├── php/                    # Linux Sury, Windows Scoop
    ├── toolchain/              # fallback Rust + C compiler
    └── vscode/                 # settings.json dari mesin Windows
```

Tidak disimpan di repo: config git pribadi (nama/email/credential), shell rc pribadi, secret plaintext, state/log, dan file font.

## Linux

### 1. Pasang paket/aplikasi

```bash
./install.sh                         # pilih nomor interaktif
./install.sh base nvim               # pilih komponen lewat argumen
./install.sh --lazyvim               # kebutuhan resmi LazyVim
./install.sh --full                  # semua komponen inti + apt non-interaktif
```

Komponen inti:
1. `base` — paket dasar (`git`, `curl`, `tar`) + Vite+ lewat official installer (`vp` mengurus Node.js + pnpm)
2. `nvim` — Neovim + dependensi (unduh Neovim resmi bila belum ada)
3. `scripts` — dependensi helper script
4. `env` — `age` (pasang `sops` terpisah bila apt tidak menyediakan)

`opencode` dan `bun` dipasang manual/native di luar installer ini. Vite+ sudah menyediakan Node.js dan pnpm yang dibutuhkan keduanya.

`--lazyvim` memasang kebutuhan LazyVim sesuai dokumentasi resmi: Neovim >= 0.11.2, `git`, `curl`, `tar`, C compiler (`build-essential`), `tree-sitter-cli`, `ripgrep`, `fd-find`, `fzf`, dan `lazygit`. Neovim, `tree-sitter-cli`, dan `lazygit` diunduh lewat helper resmi ke `~/.local`. Nerd Font tetap opsional lewat `fonts/install.sh`.

Menu menerima nomor dipisah koma (`1,3,5`), `a` untuk semua, Enter untuk batal. Default kosong.

`install.sh` hanya memasang paket/aplikasi. Paket apt ditanyakan sekali sebagai ringkasan; tanpa `--full` dan non-interaktif, paket apt tidak dipasang.

### 2. Deploy/update config

```bash
./deploy.sh                          # pilih nomor interaktif
./deploy.sh nvim opencode            # pilih komponen lewat argumen
./deploy.sh --lazyvim                # copy config LazyVim ke ~/.config/nvim
./deploy.sh --full                   # semua komponen deploy
```

Komponen deploy Linux: `nvim`, `opencode`, `scripts`, `env`. `--lazyvim` khusus menyalin `config/nvim` ke `~/.config/nvim` seperti cara official LazyVim (bukan symlink); target lama dibackup dulu. Jalankan ulang `./deploy.sh --lazyvim` untuk update config.

`deploy.sh` hanya memasang/update config:
- target lama dibackup ke `~/.dotfiles-backup/<timestamp>/`;
- config di-symlink ke repo; edit di repo langsung berlaku;
- target yang sudah symlink ke repo di-skip tanpa backup ulang;
- `~/.local/bin` dipastikan ada di `PATH` lewat blok aman di `~/.bashrc` (file lama dibackup).

Update config dari repo:

```bash
git pull
./deploy.sh --full
```

`deploy.sh` tidak memasang paket/aplikasi. Update aplikasi tetap lewat apt, `update-nvim`, atau `update-lazygit`.

## Windows

Mendukung Windows PowerShell 5.1. Aplikasi lewat Scoop dari `windows/scoop.json`; Vite+ lewat official installer. `opencode`, `bun`, dan `vscode` dipasang manual/native di luar installer.

### 1. Pasang paket/aplikasi

```powershell
.\install.ps1                         # pilih nomor interaktif
.\install.ps1 base nvim               # pilih komponen lewat argumen
.\install.ps1 -LazyVim                # kebutuhan resmi LazyVim
.\install.ps1 -Full                   # komponen inti tanpa extras
.\install.ps1 -DryRun -Full           # lihat rencana tanpa install/perubahan
```

Komponen install:
1. `base` — Scoop `git`, `extras/lazygit`, `starship`, `7zip`, `btop`, `gh` + Vite+ official installer (`vp` mengurus Node.js + pnpm)
2. `nvim` — `neovim`, `tree-sitter`, `ripgrep`, `fd`, `fzf`
3. `scripts` — dependensi helper
4. `env` — `sops`, `extras/age`
5. `wezterm` — `extras/wezterm`
6. `fonts` — Nerd Font via Scoop bucket `nerd-fonts`: `JetBrainsMono-NF`, `BitstreamVeraSansMono-NF`, `Arimo-NF`
7. `php` — extras manual: default `versions/php82` + `extras/vcredist2022` (multi-versi lewat helper)
8. `toolchain` — extras manual: `rustup-gnu`, `mingw`, `go`
9. `apps` — extras manual: `extras/heidisql`, `extras/rustdesk`

`-Full` hanya memilih komponen inti (`base`, `nvim`, `scripts`, `env`, `wezterm`, `fonts`). `php`, `toolchain`, dan `apps` tidak pernah ikut `-Full`; pilih manual lewat argumen/menu atau helper extras. `opencode`, `bun`, dan `vscode` tidak ada di menu install.

`-LazyVim` memasang kebutuhan LazyVim lewat Scoop: `git`, `neovim`, `tree-sitter`, `ripgrep`, `fd`, `fzf`, `extras/lazygit`, `mingw`.

`-DryRun` tidak bootstrap Scoop dan tidak menginstal apa pun; ia hanya menampilkan komponen, paket Scoop, status command yang sudah ada (termasuk dari Chocolatey/manual), Vite+, dan perintah yang akan dijalankan.

Install nyata:
- bootstrap Scoop resmi bila belum ada;
- tambah bucket `main`, `extras`, `versions`, `nerd-fonts` secara idempotent;
- menanyakan ringkasan paket sekali (kecuali `-Full` yang langsung memasang);
- tidak deploy config, tidak backup, dan tidak mengubah PATH helper/config.

`install.ps1` hanya memasang paket/aplikasi. Untuk config gunakan `deploy.ps1`.

### 2. Deploy/update config

```powershell
.\deploy.ps1                          # pilih nomor interaktif
.\deploy.ps1 base nvim opencode       # pilih komponen lewat argumen
.\deploy.ps1 -LazyVim                 # copy config LazyVim ke %LOCALAPPDATA%\nvim
.\deploy.ps1 -Full                    # semua komponen deploy
```

Komponen deploy: `base`, `nvim`, `opencode`, `scripts`, `env`, `wezterm`, `vscode`.

| Komponen | Target |
|---|---|
| `base` | profil Windows PowerShell 5.1 (`$PROFILE`; dari PowerShell 7 tetap ke `Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1`), Windows Terminal `settings.json`, `~/.config/starship.toml` |
| `nvim` | junction `config\nvim` -> `%LOCALAPPDATA%\nvim` |
| `nvim` + `-LazyVim` | backup lalu copy `config\nvim` -> `%LOCALAPPDATA%\nvim` (bukan junction) |
| `opencode` | hardlink/copy `config\opencode\opencode.jsonc` -> `%USERPROFILE%\.config\opencode\opencode.jsonc` saja |
| `scripts` | hardlink/copy `scripts\windows\*.ps1` -> `%USERPROFILE%\bin` |
| `env` | hardlink/copy `env\load.ps1` -> `%USERPROFILE%\bin\dotfiles-env.ps1` + folder `%APPDATA%\sops\age` |
| `wezterm` | junction `config\wezterm` -> `%USERPROFILE%\.config\wezterm` (font hanya arahan manual) |
| `vscode` | hardlink/copy `extras\vscode\settings.json` -> `%APPDATA%\Code\User\settings.json` |

Profil PowerShell hasil deploy `base` juga memuat helper `Use-Gh`: `Use-Gh work` memakai config `gh` default, `Use-Gh angger` memakai `%USERPROFILE%\.config\gh-angger`.

Perilaku deploy:
- target lama dibackup ke `%USERPROFILE%\.dotfiles-backup\<timestamp>\`;
- direktori memakai junction, file memakai hardlink dengan fallback copy;
- target yang sudah menunjuk repo atau isinya sama di-skip tanpa backup ulang (`-LazyVim` tetap backup lalu copy ulang seperti Linux);
- profil PowerShell yang dideploy hanya profil Windows PowerShell 5.1;
- JSON Windows Terminal dan VSCode divalidasi sebelum dideploy;
- `%USERPROFILE%\bin` dipastikan masuk User PATH saat deploy `scripts`/`env`;
- tidak pernah memanggil Scoop atau memasang paket.

Update config dari repo:

```powershell
git pull
.\deploy.ps1 -Full
```

Font tidak dipasang otomatis saat deploy WezTerm. Di Windows, pakai komponen `fonts`:

```powershell
.\install.ps1 fonts
```

Fallback manual tanpa Scoop: `.\fonts\install.ps1`.

## Env (SOPS + age)

Struktur:

```text
env/
  .sops.yaml
  common.env              # opsional, terenkripsi
  groups/
    app-a.env             # terenkripsi
  load.sh
  load.ps1
```

Aturan:
- `common.env`: secret yang dipakai banyak app.
- `groups/<app>.env`: secret khusus app.
- File `.env` asli selalu terenkripsi SOPS sebelum di-commit.
- Jangan taruh secret di config aplikasi. Config cukup membaca environment variable.
- Private key age tetap di luar repo.

### Setup age

Pasang `age` dan `sops` dulu. Di Linux:

```bash
sudo apt-get install age
# sops: pasang dari rilis resmi https://github.com/getsops/sops/releases bila apt tidak menyediakan
```

Di Windows (Scoop):

```powershell
scoop bucket add main
scoop bucket add extras
scoop install sops extras/age
```

Buat key age.

Linux:

```bash
mkdir -p ~/.config/sops/age
age-keygen -o ~/.config/sops/age/keys.txt
chmod 600 ~/.config/sops/age/keys.txt
```

Windows:

```powershell
mkdir "$env:APPDATA\sops\age" -Force
age-keygen -o "$env:APPDATA\sops\age\keys.txt"
# opsional bila ingin lokasi lain:
# $env:SOPS_AGE_KEY_FILE = "$env:APPDATA\sops\age\keys.txt"
```

Loader Windows otomatis memakai `%APPDATA%\sops\age\keys.txt` bila ada, dan tetap menghormati `$env:SOPS_AGE_KEY_FILE` bila sudah diset.

Salin public key (`age1...`) ke `env/.sops.yaml`, ganti `REPLACE_WITH_AGE_PUBLIC_KEY`.

### Pakai SOPS

Buat file secret:

```bash
cat > env/groups/app-a.env <<'EOF'
APP_A_API_KEY=
APP_A_DB_PASSWORD=
EOF
```

Isi nilainya, lalu enkripsi:

```bash
sops -e -i env/groups/app-a.env
```

Memuat di Linux:

```bash
source env/load.sh app-a
```

Memuat di Windows:

```powershell
.\env\load.ps1 app-a
# setelah deploy env:
.\bin\dotfiles-env.ps1 app-a
```

Loader memuat `env/common.env` kalau ada, lalu `env/groups/<app>.env`. File didekripsi ke memori/stdout, tidak ditulis ke disk. Loader Windows mencari folder repo dari lokasi script/hardlink (`fsutil hardlink list`), dengan fallback `$env:DOTFILES_ROOT` bila script di-copy. Cek tanpa menampilkan nilai:

```bash
test -n "$APP_A_API_KEY" && echo loaded
```

```powershell
if ($env:APP_A_API_KEY) { "loaded" }
```

Edit secret:

```bash
sops env/groups/app-a.env
```

Contoh Windows:

```powershell
sops env\groups\app-a.env
```

Global env:

```bash
cat > env/common.env <<'EOF'
COMMON_TOKEN=
EOF
sops -e -i env/common.env
source env/load.sh            # global saja
source env/load.sh app-a app-b
```

Catatan: `env/common.env` atau `env/groups/<app>.env` yang masih plaintext jangan di-commit. Setelah `sops -e -i`, file aman di-commit. Detail lain ada di `env/README.md`.

## Ekstra

### PHP

Tidak masuk install inti maupun `-Full`.

- Linux: repo `packages.sury.org/php` + `php8.x-cli` + `update-alternatives`. Jangan pakai metapackage `php8.2` kalau Apache diabaikan. Script: `extras/php/linux/setup.sh 8.2`.
- Windows: Scoop bucket `versions` + `scoop reset`. Komponen `install.ps1 php` memasang default `versions/php82`; multi-versi lewat:
  ```powershell
  .\extras\php\windows\setup.ps1 8.2 8.3
  ```
  Versi pertama yang disebut menjadi aktif. Config per versi di `%USERPROFILE%\scoop\persist\phpXX\cli\php.ini`. Runtime VC++ (`extras/vcredist2022`) dipastikan terpasang. Detail: `extras/php/windows/README.md`.
- Apache dan MariaDB tidak termasuk.

### Toolchain

Default tetap pakai parser Tree-sitter prebuilt. Kalau gagal, cadangan compile ada di `extras/toolchain/`:

- Linux: `extras/toolchain/linux/setup.sh` (rustup user-local + `gcc`/`make`).
- Windows: `extras/toolchain/windows/setup.ps1` (Scoop `rustup-gnu` + `mingw` hanya bila command belum ada).

Di mesin Armbian ini `rustc`, `cargo`, `tree-sitter`, `gcc`, dan `make` sudah tersedia.

### Font

Daftar font di `fonts/fonts.list`: `JetBrainsMono`, `BitstromWera`, `Arimo`. Nama `BitstromWera` adalah nama family yang terpasang; asset rilis Nerd Fonts-nya `BitstreamVeraSansMono.zip` dan sudah dipetakan di installer. Script mengunduh zip Nerd Fonts resmi tanpa compile.

- Windows (utama): komponen `fonts` di `install.ps1` memasang paket Scoop `JetBrainsMono-NF`, `BitstreamVeraSansMono-NF`, dan `Arimo-NF` dari bucket `nerd-fonts`.
- Linux: `fonts/install.sh` memasang ke `~/.local/share/fonts/NerdFonts` + `fc-cache`.
- Windows (fallback tanpa Scoop): `fonts/install.ps1` memasang per-user ke `%LOCALAPPDATA%\Microsoft\Windows\Fonts`, mendaftarkan ke `HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts`, dan memuat font ke sesi sekarang. Tidak menyentuh font sistem (`HKLM`).

### VSCode

`extras/vscode/settings.json` berasal dari setting aktif `%APPDATA%\Code\User\settings.json` di mesin Windows. Deploy lewat `.\deploy.ps1 vscode` (hardlink/copy dengan backup; JSON divalidasi). VSCode sendiri dipasang manual/native.

## Helper Windows

- `scripts/windows/update-scoop.ps1` (setelah deploy scripts: `update-scoop.ps1`): `scoop update` lalu `scoop update '*'`; gagal dengan jelas bila Scoop belum ada.
- `Use-Gh` (profil PowerShell hasil deploy `base`): pilih config `gh` per konteks. `Use-Gh work` = config default, `Use-Gh angger` = `%USERPROFILE%\.config\gh-angger`.

## Termux

Ditahan dulu untuk sementara. File `termux/` dibiarkan apa adanya.

## Status

- Config inti Linux sudah diverifikasi di mesin Armbian: `bash -n` dan test `install.sh`/`deploy.sh` dengan HOME sementara.
- Bagian Windows sudah diimplementasikan: config WezTerm/Starship/VSCode dari mesin Windows, font, env loader, installer/deployer, helper Scoop/PHP/toolchain.
- Verifikasi Windows aman dilakukan tanpa install: parse AST PowerShell, JSON valid, `install.ps1 -DryRun`, smoke test deploy/env/helper dengan folder dan command fake di temp (termasuk path nyata `install.ps1 -Full` dengan Scoop/vp palsu).
- `env/.sops.yaml` masih placeholder public key age.
- Unduhan aktual installer/font dan instalasi Scoop belum dijalankan di mesin Windows.
