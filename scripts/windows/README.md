# Windows helper scripts

Windows apps are managed with Scoop. Use `update-scoop.ps1` to update Scoop and all installed apps:

```powershell
.\scripts\windows\update-scoop.ps1
# setelah deploy scripts (hardlink/copy ke %USERPROFILE%\bin dan User PATH):
update-scoop.ps1
```

Helper ini hanya menjalankan `scoop update` lalu `scoop update '*'`; tidak bootstrap maupun memasang paket baru.

Lihat `windows/AGENT_TODO.md` untuk catatan lanjutan.
