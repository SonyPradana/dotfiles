# Toolchain Windows (Scoop)

Cadangan untuk build tool Rust/C kalau parser Tree-sitter prebuilt gagal. Tidak masuk installer inti dan tidak dipilih `-Full`.

```powershell
.\extras\toolchain\windows\setup.ps1
```

Helper:
- cek `rustc`/`cargo` dan `gcc`;
- hanya memasang `rustup-gnu` dan/atau `mingw` lewat Scoop bila command belum ada;
- membutuhkan Scoop sudah terpasang (tidak bootstrap sendiri);
- me-refresh PATH sesi berjalan lalu menampilkan lokasi command.

Catatan:
- `rustup-gnu` dan `mingw` ada di bucket Scoop `main`.
- `tree-sitter` sudah ada di grup `nvim` pada `windows/scoop.json`.
- Default parser Tree-sitter tetap prebuilt; ini hanya extras cadangan.
