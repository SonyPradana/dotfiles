param(
  [string]$SecretsFile = (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "secrets.env")
)

# TODO(windows): decrypt dotenv secrets.env with:
#   sops -d --input-type dotenv --output-type dotenv <file>
# Parse KEY=value lines and set process environment variables.
Write-Error "Env loader Windows belum diimplementasikan."
exit 1
