param(
    [int]$Port = 8787
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$env:PORT = "$Port"

Write-Host "Starting Garmin SCL API on http://127.0.0.1:$Port"
Write-Host "Mobile Team View: http://127.0.0.1:$Port/?group=mock-hanriver"
node (Join-Path $ProjectRoot "backend\server.mjs")
