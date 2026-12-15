# PHP Windows (Scoop)

Halaman download resmi PHP Windows mendukung Scoop. Untuk multi versi pakai bucket `versions`; manifest Scoop mengunduh zip official Thread Safe x64 dari php.net.

```powershell
scoop bucket add versions
scoop install versions/php81 versions/php82 versions/php83
scoop install extras/vcredist2022   # jika butuh runtime VC++
```

Pilih versi aktif:

```powershell
scoop reset php82
php -v
```

Ganti versi:

```powershell
scoop reset php83
php -v
```

Catatan:
- Jangan install `php` dari bucket `main` bersamaan kalau tidak perlu; bucket `main` mengikuti versi terbaru (saat ini 8.6).
- Config per versi disimpan Scoop di folder persist aplikasi (`cli\php.ini`). Edit di sana untuk mengaktifkan extension.
- Agent Windows perlu verifikasi nama paket, lokasi persist, dan extension saat mengerjakan mesin Windows.
- Apache dan MariaDB tidak termasuk. DB tetap terpisah (Docker atau service lain).
