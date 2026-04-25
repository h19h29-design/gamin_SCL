param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

$packagePath = Join-Path $ProjectRoot "package.json"
$dockerfilePath = Join-Path $ProjectRoot "Dockerfile"
$envExamplePath = Join-Path $ProjectRoot ".env.example"
$serverPath = Join-Path $ProjectRoot "backend\server.mjs"

foreach ($path in @($packagePath, $dockerfilePath, $envExamplePath, $serverPath)) {
    if (-not (Test-Path $path -PathType Leaf)) {
        throw "Missing deployment artifact: $path"
    }
}

$package = Get-Content $packagePath -Raw | ConvertFrom-Json
if ($package.scripts.start -ne "node backend/server.mjs") {
    throw "package.json start script must run backend/server.mjs."
}
if ($package.engines.node -ne ">=24") {
    throw "package.json must require Node >=24 because node:sqlite is used."
}

$dockerfile = Get-Content $dockerfilePath -Raw
foreach ($needle in @("node:24-alpine", "HOST=0.0.0.0", "SCL_DATA_PATH=/data/scl-store.db", "COPY backend", "COPY webapp", "CMD [""npm"", ""start""]")) {
    if ($dockerfile -notmatch [regex]::Escape($needle)) {
        throw "Dockerfile missing deployment setting: $needle"
    }
}

$envExample = Get-Content $envExamplePath -Raw
foreach ($needle in @("HOST=", "PORT=", "SCL_DATA_PATH=")) {
    if ($envExample -notmatch [regex]::Escape($needle)) {
        throw ".env.example missing setting: $needle"
    }
}

$server = Get-Content $serverPath -Raw
foreach ($needle in @("process.env.HOST", "process.env.PORT", "process.env.SCL_DATA_PATH", "node:sqlite")) {
    if ($server -notmatch [regex]::Escape($needle)) {
        throw "backend/server.mjs missing env usage: $needle"
    }
}

Write-Host "Deployment config validation passed"
