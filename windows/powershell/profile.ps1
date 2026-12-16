if (Get-Command starship -ErrorAction SilentlyContinue) {
    Invoke-Expression (& starship init powershell)
}

# gh-cli auth berdasarkan lokasi ("/.dev")
function Use-Gh {
    param(
        [ValidateSet("work", "angger")]
        [string]$profile = "work"
    )
    if ($profile -eq "angger") {
        $env:GH_CONFIG_DIR = "$HOME\.config\gh-angger"
        Write-Host "GH_CONFIG_DIR -> $env:GH_CONFIG_DIR" -ForegroundColor Green
    } else {
        Remove-Item Env:GH_CONFIG_DIR -ErrorAction SilentlyContinue
        Write-Host "GH_CONFIG_DIR direset (default)" -ForegroundColor Yellow
    }
}
