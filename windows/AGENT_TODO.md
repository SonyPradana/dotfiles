# Windows continuation instructions

File ini untuk agent yang melanjutkan bagian Windows. Bagian Linux sudah diverifikasi di mesin Armbian; semua script Windows sengaja masih skeleton `TODO(windows)`.

## Status repo

- Branch kerja: `feat/restructure-dotfiles`, target PR draft ke `main`.
- PR: https://github.com/SonyPradana/dotfiles/pull/2
- Installer paket Windows: `install.ps1` (skeleton).
- Deploy/update config Windows: `deploy.ps1` (skeleton).
- Config Windows yang sudah disimpan: `windows/scoop.json`, `windows/terminal/settings.json`, `windows/powershell/profile.ps1`.
- Config yang sengaja dikomentari untuk diisi dari Windows: `config/wezterm/wezterm.lua`, `config/starship.toml`.
- `extras/vscode/` masih skeleton; `extras/php/windows/` dan `extras/toolchain/windows/` masih skeleton.

## Keputusan final yang harus diikuti

- Tanpa chezmoi. Native config + PowerShell/shell script.
- Dipisah: `install.ps1` hanya pasang paket/aplikasi lewat Scoop; `deploy.ps1` hanya pasang/update config, backup, junction/hardlink, dan PATH. Komponen dan menu sama.
- Flag `-LazyVim` disiapkan sebagai padanan `--lazyvim`: `install.ps1 -LazyVim` memasang kebutuhan resmi LazyVim; `deploy.ps1 -LazyVim` menyalin `config/nvim` ke `%LOCALAPPDATA%\nvim` dengan backup (bukan junction), mirip official.
- Jangan tambahkan config git pribadi (`config/git` sudah dihapus). Jangan menyimpan nama/email, token, atau credential helper permanen.
- Jangan menyimpan `.bashrc`, `.zshrc`, `.profile`, atau shell config pribadi lain.
- OpenCode disimpan hanya `config/opencode/opencode.jsonc` tanpa secret; API key lewat env SOPS. Jangan bawa AGENTS/agents/commands/skills/plugins.
- Neovim memakai LazyVim. PHPantom harus PATH-only: cari `phpantom_lsp` lewat `exepath`, tanpa path hardcoded.
- Env memakai SOPS + age dengan struktur `env/common.env` dan `env/groups/<app>.env`; jangan buat contoh kalau tidak diminta. File `.env` asli harus terenkripsi sebelum commit.
- PHP Windows memakai Scoop bucket `versions` + `scoop reset`, bukan zip manual/junction buatan sendiri. Build Scoop sudah Thread Safe x64.
- Default Tree-sitter tetap prebuilt. Rust + C compiler hanya extras cadangan di `extras/toolchain/`.
- Apache dan MariaDB extras sudah di-skip. Jangan tambahkan kembali kecuali user meminta.
- Termux ditahan; jangan ubah `termux/` atau `extras/php/termux/` sekarang.
- VSCode dan WezTerm + Starship dibiarkan diisi dari mesin Windows berdasarkan config aktif terbaru.

## Tujuan Windows

1. Isi config Windows yang masih skeleton:
   - `config/wezterm/wezterm.lua`: config WezTerm aktif di Windows, path font, shell default.
   - `config/starship.toml`: config Starship aktif di Windows.
   - `extras/vscode/settings.json`: salin setting VSCode aktif dari `%APPDATA%\Code\User\settings.json`, bersihkan data pribadi/secret.
   - `fonts/install.ps1`: unduh font di `fonts/fonts.list`, ekstrak ke `%LOCALAPPDATA%\Microsoft\Windows\Fonts`, daftarkan ke registry user.
   - `env/load.ps1`: loader PowerShell untuk `env/common.env` + `env/groups/<app>.env` memakai `sops -d --input-type dotenv --output-type dotenv`.
   - `extras/php/windows/setup.ps1`: helper Scoop PHP multi-versi.
   - `extras/toolchain/windows/setup.ps1`: helper Scoop Rust/MinGW cadangan.
   - `scripts/windows/update-scoop.ps1`: implementasi update Scoop + aplikasi.

2. Implement `install.ps1` (paket saja):
   - Menu pilihan nomor interaktif, menerima argumen posisional, dan `-Full`.
   - Komponen inti minimal: `base`, `nvim`, `opencode`, `scripts`, `env`.
   - Komponen opsional hanya setelah confignya siap: `wezterm`, `vscode`, `php`, `toolchain`.
   - Jangan tampilkan Apache/MariaDB/Termux.
   - Default menu kosong untuk aman. `-Full` memilih semua dan install paket Scoop sekaligus.
   - Prompt paket Scoop sekali per ringkasan, bukan per aplikasi.
   - Aplikasi lewat Scoop dari `windows/scoop.json`; cek nama paket/bucket saat verifikasi.
   - Jangan deploy config, backup, atau mengubah PATH di script ini.

3. Implement `deploy.ps1` (config saja):
   - Menu dan komponen sama dengan `install.ps1`; dukung argumen posisional dan `-Full`.
   - Backup target lama ke `%USERPROFILE%\.dotfiles-backup\<timestamp>\` sebelum mengganti.
   - Direktori config pakai junction; file pakai hardlink dengan fallback copy.
   - Idempotent: target yang sudah menunjuk ke repo di-skip tanpa backup ulang.
   - Pastikan `%USERPROFILE%\bin` masuk user PATH bila deploy helper/env; Scoop shims sudah di PATH.
   - Jangan install paket Scoop di script ini.
   - Target deploy yang direncanakan:
     - `config/nvim` -> `%LOCALAPPDATA%\nvim`
     - `config/opencode/opencode.jsonc` -> `%USERPROFILE%\.config\opencode\opencode.jsonc`
     - `config/wezterm` -> `%USERPROFILE%\.config\wezterm`
     - `config/starship.toml` -> `%USERPROFILE%\.config\starship.toml`
     - `windows/powershell/profile.ps1` -> `$PROFILE` aktif (backup dulu; cek beda Windows PowerShell vs PowerShell 7)
     - `windows/terminal/settings.json` -> `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json` dengan backup
     - `scripts/windows` helper -> `%USERPROFILE%\bin`
     - `env/load.ps1` -> `%USERPROFILE%\bin\dotfiles-env.ps1`
     - `extras/vscode/settings.json` -> `%APPDATA%\Code\User\settings.json` dengan backup
     - `extras/php` memakai Scoop; config PHP per versi di folder persist Scoop
     - `extras/toolchain` hanya manual extras

4. PHP Windows:
   - `scoop bucket add versions`
   - install versi yang dipilih, misal `versions/php82`, `versions/php83`
   - switch dengan `scoop reset php82`
   - config per versi ada di persist Scoop (`cli\php.ini`); verifikasi lokasi exact
   - butuh VC++ runtime: `extras/vcredist2022` bila belum ada
   - jangan pasang Apache/MariaDB

5. Verifikasi:
   - parse semua `.ps1` (AST parser PowerShell)
   - smoke test di user Windows asli dengan HOME/USERPROFILE sementara bila memungkinkan, backup target asli
   - cek install paket tidak menyentuh config; deploy config tidak memanggil Scoop
   - cek `php -v`, `scoop reset`, font terdaftar, Windows Terminal settings valid JSON
   - update README Windows dan status PR
   - jangan commit token/secret/config pribadi

## Prompt siap copy

Gunakan prompt ini di sesi agent Windows:

```text
Lanjutkan bagian Windows dari repo dotfiles SonyPradana/dotfiles, branch feat/restructure-dotfiles (PR draft #2 ke main, commit terbaru 2f2512e).

Baca dulu windows/AGENT_TODO.md dan README.md. Bagian Linux sudah selesai dan terverifikasi di Armbian. Fokus sekarang mengisi semua script/config Windows yang masih skeleton TODO(windows).

Acuan dari bagian Linux yang sudah selesai:
- install.sh hanya pasang paket/aplikasi; deploy.sh hanya pasang/update config, backup, symlink, dan PATH. Jangan campur keduanya.
- Komponen deploy Linux: nvim, opencode, scripts, env. Config pribadi htop/lazygit sudah dihapus dari PR.
- OpenCode di repo hanya config/opencode/opencode.jsonc; AGENTS/agents/commands/skills/plugins tidak ikut.
- Flag --lazyvim sudah ada: install.sh --lazyvim memasang kebutuhan resmi LazyVim (Neovim >= 0.11.2, git, curl, tar, C compiler, tree-sitter-cli, ripgrep, fd, fzf, lazygit); deploy.sh --lazyvim backup lalu copy config/nvim ke ~/.config/nvim (bukan symlink), mirip official LazyVim. Padanan Windows: install.ps1 -LazyVim memasang paket Scoop yang dibutuhkan LazyVim; deploy.ps1 -LazyVim backup lalu copy config/nvim ke %LOCALAPPDATA%\nvim (bukan junction).

Kerjakan:
1. Isi config Windows terbaru dari mesin ini: config/wezterm/wezterm.lua, config/starship.toml, extras/vscode/settings.json, fonts/install.ps1.
2. Implement env/load.ps1 untuk env/common.env + env/groups/<app>.env dengan SOPS dotenv.
3. Implement install.ps1 (paket saja): menu nomor interaktif, argumen posisional, -Full, -LazyVim, Scoop dari windows/scoop.json. Jangan deploy config di script ini.
4. Implement deploy.ps1 (config saja): menu yang sama, argumen posisional, -Full, -LazyVim (copy config/nvim, bukan junction), backup ke %USERPROFILE%\.dotfiles-backup\<timestamp>\, junction/hardlink/copy fallback, pastikan %USERPROFILE%\bin di user PATH, idempotent. Jangan install paket Scoop di script ini.
5. Implement helper Windows: scripts/windows/update-scoop.ps1, extras/php/windows/setup.ps1 (Scoop versions bucket + scoop reset, tanpa Apache/MariaDB), extras/toolchain/windows/setup.ps1 (Scoop rust + mingw, hanya extras cadangan).
6. Jangan tambah config git pribadi, shell rc pribadi, Apache/MariaDB, atau Termux. Termux ditahan. PHP Windows wajib lewat Scoop, bukan zip manual/junction. Tree-sitter default prebuilt.
7. Verifikasi semua PowerShell, smoke test aman dengan backup, update README Windows dan checklist PR, commit + push ke branch yang sama. Jangan commit secret.
```
