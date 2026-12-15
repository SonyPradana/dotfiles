# PHP (extras)

PHP sengaja dipisah dari install inti. Apache dan MariaDB tidak termasuk di sini.

- Linux: repo Sury + `update-alternatives` untuk multi versi CLI. Lihat `linux/setup.sh`.
- Windows: Scoop bucket `versions` + `scoop reset`. Lihat `windows/README.md`.
- Template config minimal ada di `config/php.ini`; config sistem Linux dibuat otomatis oleh paket di `/etc/php/<versi>/cli/php.ini`.

## Linux

Jangan install metapackage `php8.2` kalau Apache diabaikan, karena itu bisa menarik `libapache2-mod-php8.2` atau FPM/CGI. Pakai `php8.2-cli`.

Contoh:

```bash
./extras/php/linux/setup.sh 8.2
./extras/php/linux/setup.sh 8.3 php8.3-mysql php8.3-mbstring
```

Script menambah repo `packages.sury.org/php`, lalu install CLI versi yang diminta. Jalankan dengan user biasa; script memanggil `sudo` sendiri bila perlu.

Pilih versi default:

```bash
update-alternatives --display php
sudo update-alternatives --set php /usr/bin/php8.3
php -v
```

Pakai versi tertentu tanpa ganti default:

```bash
php8.2 artisan serve
php8.3 composer install
```

Extension dipasang terpisah per versi, misal `php8.2-mysql`, `php8.2-mbstring`, dan seterusnya.

## Windows

Lihat `windows/README.md`. Ringkasnya: pakai Scoop bucket `versions`, bukan zip manual.

```powershell
.\extras\php\windows\setup.ps1 8.2 8.3
```

Versi pertama yang disebut menjadi aktif. Tidak masuk install inti maupun `-Full`.

## Catatan

- Repo Sury adalah repo pihak ketiga yang umum dipakai untuk PHP Ubuntu/Debian.
- Menambah repo Sury bisa meng-upgrade paket PHP yang sudah terpasang. Backup/snapshot dulu.
- Termux belum disentuh untuk sementara.
