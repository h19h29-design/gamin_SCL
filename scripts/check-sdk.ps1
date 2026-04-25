param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

$resolved = & (Join-Path $ProjectRoot "scripts\resolve-ciq-env.ps1")
if ($resolved.JavaFound) {
    Write-Host "Java found: $($resolved.JavaHome)"
}
else {
    Write-Host "Java not found. Install JDK 17+ or set JAVA_HOME."
}

if ($resolved.CiqFound) {
    Write-Host "Connect IQ SDK found: $($resolved.CiqHome)"
    exit 0
}

$candidates = @()
if ($env:CIQ_HOME) {
    $candidates += $env:CIQ_HOME
}

$commonRoots = @(
    (Join-Path $env:USERPROFILE "AppData\Roaming\Garmin\ConnectIQ"),
    "C:\Garmin\ConnectIQ",
    "C:\Program Files\Garmin\ConnectIQ",
    "C:\Program Files (x86)\Garmin\ConnectIQ"
)

foreach ($root in $commonRoots) {
    if (Test-Path $root) {
        $candidates += $root
    }
}

$monkeycCommands = @(Get-Command monkeyc -ErrorAction SilentlyContinue)
if ($monkeycCommands.Count -gt 0) {
    Write-Host "monkeyc found on PATH: $($monkeycCommands[0].Source)"
    exit 0
}

foreach ($candidate in ($candidates | Select-Object -Unique)) {
    $monkeycBat = Join-Path $candidate "bin\monkeyc.bat"
    $monkeycExe = Join-Path $candidate "bin\monkeyc.exe"
    if (Test-Path $monkeycBat -PathType Leaf) {
        Write-Host "monkeyc found: $monkeycBat"
        exit 0
    }
    if (Test-Path $monkeycExe -PathType Leaf) {
        Write-Host "monkeyc found: $monkeycExe"
        exit 0
    }
}

Write-Host "Connect IQ SDK not found. Set CIQ_HOME or add monkeyc to PATH for SDK build validation."
exit 2
