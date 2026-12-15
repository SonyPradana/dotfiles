# Env (SOPS + age)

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

## Setup awal

1. Pasang `age` dan `sops`.

Linux: `sudo apt-get install age`; pasang `sops` dari rilis resmi bila apt tidak menyediakan.

Windows: `scoop install sops extras/age` (bucket `main` dan `extras`).

2. Buat key age.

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

3. Salin public key (`age1...`) ke `env/.sops.yaml`, ganti `REPLACE_WITH_AGE_PUBLIC_KEY`.
4. Private key tetap di luar repo. Jangan pernah commit.

## Satu env app

```bash
cat > env/groups/app-a.env <<'EOF'
APP_A_API_KEY=
APP_A_DB_PASSWORD=
EOF
# isi nilainya, lalu enkripsi
sops -e -i env/groups/app-a.env
```

Memuat di Linux:

```bash
source env/load.sh app-a
```

Loader memuat `env/common.env` kalau ada, lalu `env/groups/app-a.env`. File didekripsi ke memori/stdout, tidak ditulis ke disk.

Cek tanpa menampilkan nilai:

```bash
test -n "$APP_A_API_KEY" && echo loaded
```

Memuat di Windows (setelah `load.ps1` diimplementasikan):

```powershell
.\env\load.ps1 app-a
```

## Global env

Buat `env/common.env` dengan format yang sama, lalu enkripsi:

```bash
sops -e -i env/common.env
```

Memuat global saja:

```bash
source env/load.sh
```

Memuat global + beberapa app:

```bash
source env/load.sh app-a app-b
```

## Edit secret

Linux:

```bash
sops env/groups/app-a.env
```

Windows:

```powershell
sops env\groups\app-a.env
```

SOPS membuka editor sementara, lalu enkripsi lagi saat disimpan.

Catatan: `env/common.env` atau `env/groups/<app>.env` yang masih plaintext jangan di-commit. Setelah `sops -e -i`, file aman di-commit.
