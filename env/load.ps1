param(
  [string]$SecretsFile = (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "secrets.env")
)
$ErrorActionPreference = "Stop"
if (-not (Test-Path $SecretsFile)) { throw "Secrets file not found: $SecretsFile" }
if (-not (Get-Command sops -ErrorAction SilentlyContinue)) { throw "sops not installed." }
$lines = & sops -d --input-type dotenv --output-type dotenv $SecretsFile
if ($LASTEXITCODE -ne 0) { throw "sops failed to decrypt $SecretsFile" }
foreach ($line in $lines) {
  if ($line -match '^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
    $Key = $Matches[1]
    $Value = $Matches[2].Trim()
    if (($Value.StartsWith('"') -and $Value.EndsWith('"')) -or ($Value.StartsWith("'") -and $Value.EndsWith("'"))) {
      $Value = $Value.Substring(1, $Value.Length - 2)
    }
    [Environment]::SetEnvironmentVariable($Key, $Value, "Process")
  }
}
