param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$Apps
)

# TODO(windows): implement the env loader:
# - resolve repo env directory from this script (follow junction/symlink)
# - load env/common.env if present
# - load env/groups/<app>.env for each app argument
# - decrypt with: sops -d --input-type dotenv --output-type dotenv <file>
# - parse KEY=value lines and set process environment variables
# - validate app names; do not write plaintext secrets to disk
Write-Error "Env loader Windows belum diimplementasikan."
exit 1
