$ErrorActionPreference = "Stop"
if (-not (Get-Command scoop -ErrorAction SilentlyContinue)) {
    throw "scoop not found"
}
scoop update
scoop update *
