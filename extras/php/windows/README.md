# PHP Windows (Scoop)

Halaman download resmi PHP Windows mendukung Scoop. Untuk multi versi pakai bucket `versions`; manifest Scoop mengunduh zip official Thread Safe x64 dari php.net.

Cara termudah:

```powershell
.\extras\php\windows\setup.ps1 8.2
.\extras\php\windows\setup.ps1 8.2 8.3
```

Helper:
- memastikan Scoop sudah ada (tidak bootstrap sendiri);
- menambah bucket `versions` dan `extras` bila belum ada;
- memastikan runtime `extras/vcredist2022` terpasang;
- memasang `versions/php82`, `versions/php83`, dst.;
- menjadikan versi **pertama** yang disebut sebagai versi aktif (`scoop reset`), jadi `setup.ps1 8.2 8.3` mengaktifkan `php82`;
- menampilkan lokasi config per versi di `%USERPROFILE%\scoop\persist\phpXX\cli\php.ini` tanpa menimpa config.

Manual Scoop:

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

Komponen `install.ps1 php` memasang default `versions/php82` + `extras/vcredist2022`; untuk multi versi gunakan helper di atas.

Catatan:
- Jangan install `php` dari bucket `main` bersamaan kalau tidak perlu; bucket `main` mengikuti versi terbaru.
- Config per versi disimpan Scoop di folder persist aplikasi (`cli\php.ini`). Edit di sana untuk mengaktifkan extension.
- Apache dan MariaDB tidak termasuk. DB tetap terpisah (Docker atau service lain).
