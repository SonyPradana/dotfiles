# Toolchain Windows (Scoop)

Cadangan untuk build tool Rust/C kalau parser Tree-sitter prebuilt gagal.

Contoh rencana saat di mesin Windows:

```powershell
scoop install rust
scoop install mingw
```

Catatan:
- `rust`/`rustup` dan `mingw` ada di bucket Scoop `main`.
- Verifikasi nama paket dan PATH di mesin Windows.
- `tree-sitter` sudah ada di grup `nvim` pada `windows/scoop.json`.
- Jangan jadikan ini default install; ini hanya extras.
