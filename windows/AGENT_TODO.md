# Windows implementation notes

Bagian Windows sudah diimplementasikan di branch `feat/restructure-dotfiles` (PR draft #2 ke `main`). File ini merangkum keputusan final dan status.

## Status repo

- Branch kerja: `feat/restructure-dotfiles`, target PR draft ke `main`.
- PR: https://github.com/SonyPradana/dotfiles/pull/2
- Installer paket Windows: `install.ps1` (Scoop dari `windows/scoop.json` + Vite+ official installer).
- Deploy/update config Windows: `deploy.ps1` (junction/hardlink/copy + backup + PATH).
- Config Windows: `windows/scoop.json`, `windows/terminal/settings.json`, `windows/powershell/profile.ps1`, `config/wezterm/wezterm.lua`, `config/starship.toml`, `extras/vscode/settings.json`.
- Loader env: `env/load.ps1`.
- Font: `fonts/fonts.list` (`JetBrainsMono`, `BitstromWera`, `Arimo`) + `fonts/install.ps1`.
- Helper Windows: `scripts/windows/update-scoop.ps1`, `extras/php/windows/setup.ps1`, `extras/toolchain/windows/setup.ps1`.

## Keputusan final

- Tanpa chezmoi. Native config + PowerShell/shell script.
- Dipisah: `install.ps1` hanya pasang paket/aplikasi; `deploy.ps1` hanya pasang/update config, backup, junction/hardlink, dan PATH.
- Semua script PowerShell harus kompatibel Windows PowerShell 5.1.
- Vite+ (`vp`) masuk komponen `base` di Linux dan Windows lewat official installer, dengan `VP_NODE_MANAGER=yes`; Vite+ mengurus Node.js + pnpm. Tidak ada paket `nodejs`/`pnpm` terpisah.
- `opencode`, `bun`, dan `vscode` dipasang manual/native, bukan lewat Scoop/apt. Config `opencode.jsonc` dan `extras/vscode/settings.json` tetap dideploy lewat `deploy.ps1`.
- Install Windows: komponen menu `base nvim scripts env wezterm php toolchain`. `-Full` hanya komponen inti (`base`, `nvim`, `scripts`, `env`, `wezterm`); `php` dan `toolchain` extras manual tidak pernah ikut `-Full`. `-LazyVim` memasang kebutuhan LazyVim. `-DryRun` menampilkan rencana/status tanpa perubahan. `opencode` dan `vscode` tidak ada di menu install.
- Deploy Windows: 7 komponen config `base nvim opencode scripts env wezterm vscode`; `-Full` memilih ketujuhnya; `-LazyVim` backup lalu copy `config/nvim` ke `%LOCALAPPDATA%\nvim` (bukan junction). Profile hanya Windows PowerShell 5.1. Deploy `wezterm` hanya mencetak arahan menjalankan `fonts/install.ps1` manual.
- `install.ps1 -LazyVim` memasang paket Scoop LazyVim: `git`, `neovim`, `tree-sitter`, `ripgrep`, `fd`, `fzf`, `extras/lazygit`, `mingw`.
- Jangan tambahkan config git pribadi, shell rc pribadi, Apache/MariaDB, atau mengubah Termux.
- OpenCode disimpan hanya `config/opencode/opencode.jsonc` tanpa secret; API key lewat env SOPS.
- Neovim memakai LazyVim. PHPantom PATH-only: cari `phpantom_lsp` lewat `exepath`, tanpa path hardcoded.
- Env memakai SOPS + age struktur `env/common.env` dan `env/groups/<app>.env`, private key Windows di `%APPDATA%\sops\age\keys.txt`; loader menghormati `$env:SOPS_AGE_KEY_FILE`, dekripsi ke memori tanpa plaintext ke disk, resolve repo lewat hardlink/`fsutil` atau fallback `$env:DOTFILES_ROOT`.
- PHP Windows memakai Scoop bucket `versions` + `scoop reset`; helper `setup.ps1 8.2 8.3` menjadikan versi pertama aktif; runtime `extras/vcredist2022`; tanpa Apache/MariaDB/zip manual. `install.ps1 php` default `versions/php82`.
- Toolchain Rust + MinGW hanya extras manual `extras/toolchain/windows/setup.ps1`; default Tree-sitter tetap prebuilt.
- Font list mengikuti config WezTerm/Terminal: `JetBrainsMono`, `BitstromWera`, `Arimo`; `BitstromWera` dipetakan ke asset `BitstreamVeraSansMono.zip`.
- Backup Windows: `%USERPROFILE%\.dotfiles-backup\<timestamp>\`; direktori junction, file hardlink fallback copy; idempotent skip bila sudah sama.

## Verifikasi yang dilakukan

- Parse AST semua `.ps1` lolos di Windows PowerShell 5.1.
- Validasi JSON `windows/scoop.json`, `windows/terminal/settings.json`, `extras/vscode/settings.json`, config Neovim.
- `install.ps1 -DryRun` untuk `-Full`, `-LazyVim`, `php toolchain` dijalankan tanpa bootstrap/install.
- Smoke test deploy, env loader, helper PHP/toolchain/update-scoop, dan path nyata `install.ps1 -Full` dengan folder/command fake (Scoop/vp palsu) di temp; tidak ada instalasi Scoop/font/Vite+ atau perubahan registry/PATH asli.
- `env/.sops.yaml` masih placeholder public key age.
- Unduhan aktual font/Vite+ dan instalasi Scoop belum dijalankan di mesin Windows.
