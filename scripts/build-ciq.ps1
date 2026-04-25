param(
    [string]$Device = "edge840",
    [string]$OutputDir = "build",
    [string]$DeveloperKey = ""
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$resolved = & (Join-Path $ProjectRoot "scripts\resolve-ciq-env.ps1")

if (-not $resolved.JavaFound) {
    throw "Java not found. Install JDK 17+ or set JAVA_HOME."
}

if (-not $resolved.CiqFound) {
    throw "Connect IQ SDK not found. Use SDK Manager, set active SDK, then rerun."
}

$env:JAVA_HOME = $resolved.JavaHome
$env:CIQ_HOME = $resolved.CiqHome
$env:Path = "$($resolved.JavaHome)\bin;$($resolved.CiqHome)\bin;$env:Path"

if ([string]::IsNullOrWhiteSpace($DeveloperKey)) {
    $candidateKeys = @(
        (Join-Path $ProjectRoot "developer_key.der"),
        (Join-Path $env:USERPROFILE "Garmin\developer_key.der"),
        (Join-Path $env:USERPROFILE ".garmin\developer_key.der"),
        (Join-Path $env:APPDATA "Garmin\ConnectIQ\developer_key.der")
    )

    foreach ($candidate in $candidateKeys) {
        if (Test-Path $candidate -PathType Leaf) {
            $DeveloperKey = $candidate
            break
        }
    }
}

if ([string]::IsNullOrWhiteSpace($DeveloperKey) -or -not (Test-Path $DeveloperKey -PathType Leaf)) {
    throw "developer_key.der not found. Generate one with VS Code Monkey C extension or SDK tools, then pass -DeveloperKey."
}

$outDir = Join-Path $ProjectRoot $OutputDir
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outFile = Join-Path $outDir "garmin-scl-$Device.prg"

& (Join-Path $env:CIQ_HOME "bin\monkeyc.bat") `
    -f (Join-Path $ProjectRoot "monkey.jungle") `
    -d $Device `
    -o $outFile `
    -y $DeveloperKey

Write-Host "Build output: $outFile"
