param(
    [switch]$WithSdk,
    [switch]$WithSimulator,
    [string[]]$Devices = @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850"),
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

function Assert-File {
    param([string]$RelativePath)
    $path = Join-Path $ProjectRoot $RelativePath
    if (-not (Test-Path $path -PathType Leaf)) {
        throw "Missing release file: $RelativePath"
    }
}

function Assert-Content {
    param(
        [string]$RelativePath,
        [string]$Pattern
    )
    $path = Join-Path $ProjectRoot $RelativePath
    $content = Get-Content $path -Raw -Encoding UTF8
    if ($content -notmatch $Pattern) {
        throw "$RelativePath missing required release content: $Pattern"
    }
}

& (Join-Path $ProjectRoot "scripts\run-harness.ps1")

foreach ($file in @(
    "README.md",
    "CHANGELOG.md",
    "TEST_RESULTS.md",
    "ROADMAP.md",
    "AGENTS.md",
    "docs\requirements.md",
    "docs\architecture.md",
    "docs\api-contracts.md",
    "docs\testing.md",
    "docs\deployment.md",
    "release-notes\v0.2.0-alpha.md",
    "package.json",
    "Dockerfile",
    ".env.example"
)) {
    Assert-File $file
}

Assert-Content "README.md" "Edge 540"
Assert-Content "README.md" "SCL group access key"
Assert-Content "CHANGELOG.md" "0.2.0-alpha"
Assert-Content "docs\api-contracts.md" "GROUP_EXPIRED"
Assert-Content "docs\deployment.md" "scl-store.db"
Assert-Content "TEST_RESULTS.md" "cleanup"

$downloadPath = Join-Path $env:USERPROFILE "Downloads\Garmin_SCL_MVP_2026-04-25"
if (-not (Test-Path $downloadPath -PathType Container)) {
    throw "Missing download artifact folder: $downloadPath"
}
foreach ($file in @("README.md", "CHANGELOG.md", "TEST_RESULTS.md", "package.json", "Dockerfile")) {
    if (-not (Test-Path (Join-Path $downloadPath $file) -PathType Leaf)) {
        throw "Missing download artifact: $file"
    }
}

if ($WithSdk) {
    foreach ($device in $Devices) {
        & (Join-Path $ProjectRoot "scripts\run-harness.ps1") -WithSdk -Device $device
    }
}

if ($WithSimulator) {
    & (Join-Path $ProjectRoot "scripts\run-harness.ps1") -WithSdk -WithSimulator -Device "edge840"
}

Write-Host "Release validation passed"
