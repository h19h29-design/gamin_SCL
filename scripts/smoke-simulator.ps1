param(
    [string]$Device = "edge840",
    [int]$DurationSeconds = 10,
    [switch]$Build,
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

function Get-RecentSimulatorLogs {
    param([datetime]$Since)

    $roots = @(
        $env:TEMP,
        (Join-Path $env:APPDATA "Garmin"),
        (Join-Path $env:LOCALAPPDATA "Garmin")
    ) | Where-Object { $_ -and (Test-Path $_) }

    $files = @()
    foreach ($root in $roots) {
        $files += Get-ChildItem $root -Recurse -Include *.log,*.txt,*.yml -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -ge $Since }
    }

    return $files | Sort-Object LastWriteTime -Descending -Unique
}

$resolved = & (Join-Path $ProjectRoot "scripts\resolve-ciq-env.ps1")
if (-not $resolved.JavaFound) {
    throw "Java not found. Install JDK 17+ or set JAVA_HOME."
}
if (-not $resolved.CiqFound) {
    throw "Connect IQ SDK not found. Install SDK Manager output or set CIQ_HOME."
}

$env:JAVA_HOME = $resolved.JavaHome
$env:CIQ_HOME = $resolved.CiqHome
$env:Path = "$($resolved.JavaHome)\bin;$($resolved.CiqHome)\bin;$env:Path"

if ($Build) {
    & (Join-Path $ProjectRoot "scripts\build-ciq.ps1") -Device $Device
}

$program = Join-Path $ProjectRoot "build\garmin-scl-$Device.prg"
if (-not (Test-Path $program -PathType Leaf)) {
    throw "Program not found: $program. Run .\scripts\run-harness.ps1 -WithSdk -Device $Device first or pass -Build."
}

$buildDir = Join-Path $ProjectRoot "build"
New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
$logStamp = Get-Date -Format "yyyyMMdd-HHmmss"
$monkeydoOut = Join-Path $buildDir "simulator-smoke-$logStamp.out.log"
$monkeydoErr = Join-Path $buildDir "simulator-smoke-$logStamp.err.log"

$simulatorProcess = Get-Process | Where-Object {
    $_.ProcessName -in @("simulator", "connectiq")
} | Select-Object -First 1

if (-not $simulatorProcess) {
    $connectIq = Join-Path $env:CIQ_HOME "bin\connectiq.bat"
    throw "Connect IQ simulator is not running. Start it with `"$connectIq`", then rerun this script."
}

$startedAt = Get-Date
$monkeydo = $null
try {
    $monkeydo = Start-Process `
        -FilePath (Join-Path $env:CIQ_HOME "bin\monkeydo.bat") `
        -ArgumentList @("`"$program`"", $Device) `
        -WorkingDirectory $ProjectRoot `
        -WindowStyle Hidden `
        -RedirectStandardOutput $monkeydoOut `
        -RedirectStandardError $monkeydoErr `
        -PassThru

    Start-Sleep -Seconds $DurationSeconds

    if ($monkeydo.HasExited -and $monkeydo.ExitCode -ne 0) {
        $monkeydoOutText = if (Test-Path $monkeydoOut) { Get-Content $monkeydoOut -Raw } else { "" }
        $monkeydoErrText = if (Test-Path $monkeydoErr) { Get-Content $monkeydoErr -Raw } else { "" }
        if ($monkeydoOutText) { Write-Host $monkeydoOutText }
        if ($monkeydoErrText) { Write-Host $monkeydoErrText }
        throw "monkeydo failed for $Device. Start the Connect IQ simulator manually, then rerun this script with -SkipLaunch."
    }

    $recentLogs = @(Get-RecentSimulatorLogs -Since $startedAt)
    $crashPatterns = "Unhandled Exception|Unexpected Type Error|Stack Trace|ERROR:|ASSERT|CIQ_LOG|crash"
    $matches = @()
    foreach ($log in $recentLogs) {
        $hit = Select-String -LiteralPath $log.FullName -Pattern $crashPatterns -ErrorAction SilentlyContinue | Select-Object -First 5
        if ($hit) {
            $matches += [PSCustomObject]@{
                Path = $log.FullName
                Lines = @($hit | ForEach-Object { "L$($_.LineNumber): $($_.Line.Trim())" })
            }
        }
    }

    if ($matches.Count -gt 0) {
        $matches | ForEach-Object {
            Write-Host "Simulator log issue: $($_.Path)"
            $_.Lines | ForEach-Object { Write-Host $_ }
        }
        throw "Simulator smoke found crash/error patterns."
    }

    Write-Host "Simulator smoke passed for $Device"
}
finally {
    if ($monkeydo -and -not $monkeydo.HasExited) {
        Stop-Process -Id $monkeydo.Id -Force -ErrorAction SilentlyContinue
    }
}
