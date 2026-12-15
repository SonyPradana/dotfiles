# dotfiles

Dotfiles lintas perangkat (Linux/Armbian dan Windows), native script dan config saja. Satu cabang `main` sebagai sumber utama. Tanpa chezmoi.

## Struktur

```text
.
├── install.sh                  # Linux: pasang paket/aplikasi
├── deploy.sh                   # Linux: pasang/update config
├── install.ps1                 # Windows: pasang paket via Scoop (skeleton TODO)
├── deploy.ps1                  # Windows: pasang/update config (skeleton TODO)
├── config/
│   ├── nvim/                   # LazyVim
│   ├── opencode/opencode.jsonc # config OpenCode saja
│   ├── wezterm/wezterm.lua     # skeleton TODO(windows)
│   └── starship.toml           # skeleton TODO(windows)
├── scripts/
│   ├── linux/                  # update-lazygit, update-nvim, update-tree-sitter
│   ├── windows/                # helper PowerShell (skeleton)
│   └── termux/                 # ditahan
├── env/                        # SOPS + age: common + groups
├── fonts/                      # daftar + downloader Nerd Font
├── windows/                    # Scoop, Terminal, PowerShell, AGENT_TODO
├── termux/                     # ditahan dulu
└── extras/
    ├── php/                    # Linux Sury, Windows Scoop
    ├── toolchain/              # fallback Rust + C compiler
    └── vscode/                 # skeleton TODO(windows)
```

Tidak disimpan di repo: config git pribadi (nama/email/credential), shell rc pribadi, secret plaintext, state/log, dan file font.

## Linux

### 1. Pasang paket/aplikasi

```bash
./install.sh                         # pilih nomor interaktif
./install.sh base nvim opencode      # pilih komponen lewat argumen
./install.sh --lazyvim               # kebutuhan resmi LazyVim
./install.sh --full                  # semua komponen inti + apt non-interaktif
```

Komponen inti:
1. `base` — paket dasar (`git`, `curl`)
2. `nvim` — Neovim + dependensi (unduh Neovim resmi bila belum ada)
3. `opencode` — OpenCode
4. `scripts` — dependensi helper script
5. `env` — `age` (pasang `sops` terpisah bila apt tidak menyediakan)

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

Bagian Windows masih skeleton `TODO(windows)`. Baca `windows/AGENT_TODO.md` untuk instruksi lanjutan dan prompt siap copy.

Setelah script diisi, pemakaian direncanakan sama dengan Linux:

```powershell
# pasang paket/aplikasi via Scoop
.\install.ps1
.\install.ps1 base nvim opencode
.\install.ps1 -LazyVim
.\install.ps1 -Full

# pasang/update config (junction/hardlink + backup)
.\deploy.ps1
.\deploy.ps1 base nvim opencode
.\deploy.ps1 -LazyVim
.\deploy.ps1 -Full
```

Update config:

```powershell
git pull
.\deploy.ps1 -Full
```

Rencana Windows: aplikasi lewat Scoop dari `windows/scoop.json`; config direktori pakai junction, file pakai hardlink dengan fallback copy; backup ke `%USERPROFILE%\.dotfiles-backup\<timestamp>\`; target Neovim `%LOCALAPPDATA%\nvim`. `-LazyVim` memasang kebutuhan LazyVim lewat Scoop dan menyalin `config/nvim` ke `%LOCALAPPDATA%\nvim` dengan backup (bukan junction). OpenCode di repo hanya `opencode.jsonc`. PHP lewat Scoop, bukan zip manual. WezTerm, Starship, VSCode, font, env PowerShell, dan installer diisi dari mesin Windows.

## Env (SOPS + age)

Struktur:

```text
env/
  .sops.yaml
  common.env              # opsional, terenkripsi
  groups/
    app-a.env             # terenkripsi
  load.sh
  load.ps1                # skeleton TODO(windows)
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
$env:SOPS_AGE_KEY_FILE = "$env:APPDATA\sops\age\keys.txt"
```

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

Loader memuat `env/common.env` kalau ada, lalu `env/groups/app-a.env`. File didekripsi ke memori/stdout, tidak ditulis ke disk. Cek tanpa menampilkan nilai:

```bash
test -n "$APP_A_API_KEY" && echo loaded
```

Memuat di Windows (setelah `env/load.ps1` diimplementasikan):

```powershell
.\env\load.ps1 app-a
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

Tidak masuk install inti.

- Linux: repo `packages.sury.org/php` + `php8.x-cli` + `update-alternatives`. Jangan pakai metapackage `php8.2` kalau Apache diabaikan. Script: `extras/php/linux/setup.sh 8.2`.
- Windows: Scoop bucket `versions` + `scoop reset`. Detail: `extras/php/windows/README.md`.
- Apache dan MariaDB tidak termasuk.

### Toolchain

Default tetap pakai parser Tree-sitter prebuilt. Kalau gagal, cadangan compile ada di `extras/toolchain/`:

- Linux: `extras/toolchain/linux/setup.sh` (rustup user-local + `gcc`/`make`).
- Windows: Scoop `rust` + `mingw`.

Di mesin Armbian ini `rustc`, `cargo`, `tree-sitter`, `gcc`, dan `make` sudah tersedia.

### Font

Daftar font di `fonts/fonts.list` (default `JetBrainsMono`). Script mengunduh zip Nerd Font resmi tanpa compile.

- Linux: `fonts/install.sh` (belum dipanggil otomatis selama WezTerm masih skeleton).
- Windows: `fonts/install.ps1` skeleton TODO(windows).

## Helper Linux

- `update-lazygit`: unduh rilis resmi Linux x86_64/arm64 ke `~/.local/bin/lazygit`.
- `update-nvim`: unduh Neovim resmi x86_64/arm64 ke `~/.local/opt/nvim`, symlink `~/.local/bin/nvim`.
- `update-tree-sitter`: unduh rilis resmi `tree-sitter-cli` Linux x64/arm64 ke `~/.local/bin/tree-sitter`; fallback build via `cargo` bila binary prebuilt tidak kompatibel dengan glibc sistem.

## Termux

Ditahan dulu untuk sementara. File `termux/` dibiarkan apa adanya.

## Status

- Config inti Linux sudah diverifikasi di mesin Armbian: `bash -n` dan test `install.sh`/`deploy.sh` dengan HOME sementara.
- Script Windows sengaja skeleton `TODO(windows)`; agent Windows lanjut dari `windows/AGENT_TODO.md`.
- `env/.sops.yaml` masih placeholder public key age.
- Unduhan aktual helper/font belum dijalankan di test.
