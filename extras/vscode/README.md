# VSCode

`settings.json` di folder ini berasal dari setting aktif `%APPDATA%\Code\User\settings.json` di mesin Windows. Baris komentar lama `// "window.title": ...` dihapus supaya JSON valid; tidak ada secret pribadi di dalamnya.

Deploy lewat:

```powershell
.\deploy.ps1 vscode
```

Target: `%APPDATA%\Code\User\settings.json` dengan backup, hardlink/copy fallback, dan validasi JSON. Aplikasi VSCode sendiri dipasang manual/native di luar `install.ps1`.
