# dotfiles

Dotfiles lintas perangkat (Linux/Armbian dan Windows), native script dan config saja. Satu cabang `main` sebagai sumber utama. Tanpa chezmoi.

## Struktur

```text
.
├── install.sh                  # installer Linux, pilih nomor interaktif
├── install.ps1                 # installer Windows (skeleton TODO)
├── config/
│   ├── nvim/                   # LazyVim
│   ├── opencode/               # config/agents/commands/skills aktif
│   ├── lazygit/config.yml
│   ├── wezterm/wezterm.lua     # skeleton TODO(windows)
│   └── starship.toml           # skeleton TODO(windows)
├── scripts/
│   ├── linux/                  # update-lazygit, update-nvim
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

## Instal Linux

```bash
./install.sh                         # pilih nomor interaktif
./install.sh base nvim opencode      # pilih komponen lewat argumen
./install.sh --full                  # semua komponen inti + paket apt
```

Komponen inti:
1. `base` — config lazygit
2. `nvim` — Neovim LazyVim
3. `opencode` — OpenCode
4. `scripts` — helper `update-lazygit`, `update-nvim`
5. `env` — loader SOPS + age

Menu menerima nomor dipisah koma (`1,3,5`), `a` untuk semua, Enter untuk batal. Default kosong.

Installer hanya menyentuh komponen yang dipilih. Target lama dibackup ke `~/.dotfiles-backup/<timestamp>/`. Paket aplikasi ditanyakan sekali sebagai ringkasan. Installer memastikan `~/.local/bin` ada di `PATH` lewat blok aman di `~/.bashrc` (file `.bashrc` lama dibackup).

Linux: Neovim diunduh dari tarball resmi ke `~/.local/opt/nvim` dan symlink ke `~/.local/bin/nvim`. Helper dipasang ke `~/.local/bin`. Tidak ada `sudo` kecuali kamu setuju prompt apt.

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

Alur singkat:

```bash
# setelah public key age diisi di env/.sops.yaml
cat > env/groups/app-a.env <<'EOF'
APP_A_API_KEY=
EOF
# isi nilai, lalu enkripsi
sops -e -i env/groups/app-a.env

source env/load.sh app-a
```

`load.sh` memuat `common.env` kalau ada, lalu `groups/<app>.env`. Detail di `env/README.md`.

## PHP (extras)

Tidak masuk install inti.

- Linux: repo `packages.sury.org/php` + `php8.x-cli` + `update-alternatives`. Jangan pakai metapackage `php8.2` kalau Apache diabaikan. Script: `extras/php/linux/setup.sh 8.2`.
- Windows: Scoop bucket `versions` + `scoop reset`. Detail: `extras/php/windows/README.md`.
- Apache dan MariaDB tidak termasuk.

## Toolchain (extras)

Default tetap pakai parser Tree-sitter prebuilt. Kalau gagal, cadangan compile ada di `extras/toolchain/`:

- Linux: rustup user-local + `gcc`/`make`.
- Windows: Scoop `rust` + `mingw`.

Di mesin Armbian ini `rustc`, `cargo`, `tree-sitter`, `gcc`, dan `make` sudah tersedia.

## Windows

Bagian Windows masih skeleton. Baca `windows/AGENT_TODO.md` untuk instruksi lanjutan dan prompt siap copy.

Rencana Windows:
- Aplikasi lewat Scoop dari `windows/scoop.json`.
- Config direktori pakai junction; file pakai hardlink dengan fallback copy.
- Target Neovim: `%LOCALAPPDATA%\nvim`.
- PHP lewat Scoop, bukan zip manual.
- WezTerm, Starship, VSCode, font, env PowerShell, dan installer diisi dari mesin Windows.

## Helper Linux

- `update-lazygit`: unduh rilis resmi Linux x86_64/arm64 ke `~/.local/bin/lazygit`.
- `update-nvim`: unduh Neovim resmi x86_64/arm64 ke `~/.local/opt/nvim`, symlink `~/.local/bin/nvim`.

## Font

Daftar font di `fonts/fonts.list` (default `JetBrainsMono`). Script mengunduh zip Nerd Font resmi tanpa compile.

- Linux: `fonts/install.sh` (belum dipanggil otomatis selama WezTerm masih skeleton).
- Windows: `fonts/install.ps1` skeleton TODO(windows).

## Termux

Ditahan dulu untuk sementara. File `termux/` dibiarkan apa adanya.

## Status

- Config inti Linux sudah diverifikasi di mesin Armbian: `bash -n` dan test `install.sh` dengan HOME sementara.
- Script Windows sengaja skeleton `TODO(windows)`; agent Windows lanjut dari `windows/AGENT_TODO.md`.
- `env/.sops.yaml` masih placeholder public key age.
- Unduhan aktual helper/font belum dijalankan di test.
