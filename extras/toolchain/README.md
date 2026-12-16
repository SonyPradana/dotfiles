# Toolchain (extras)

Cadangan kalau instalasi Tree-sitter prebuilt gagal dan parser perlu di-compile lokal.

Default tetap:
- Neovim / LazyVim memakai parser prebuilt bila tersedia.
- `tree-sitter` CLI di Windows diambil dari Scoop (`windows/scoop.json`, grup `nvim`).
- Di Linux mesin ini sudah ada `rustc`, `cargo`, `tree-sitter`, `gcc`, dan `make`.

## Linux

```bash
./extras/toolchain/linux/setup.sh
```

Script:
- pasang Rust via rustup user-local kalau `rustc`/`cargo` belum ada;
- pasang `gcc` dan `make` lewat apt kalau belum ada;
- cek `tree-sitter` CLI.

Rust saja tidak cukup untuk compile parser Tree-sitter karena parser berisi kode C/C++. Karena itu C compiler tetap disiapkan.

## Windows

Lihat `windows/README.md`. Pakai Scoop untuk `rustup-gnu` dan C compiler cadangan:

```powershell
.\extras\toolchain\windows\setup.ps1
```

Tidak masuk installer inti dan tidak dipilih `-Full`.
