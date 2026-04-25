param(
    [int]$Repeat = 1,
    [switch]$WithSdk,
    [string]$Device = "edge840"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

function Invoke-Step {
    param(
        [string]$Name,
        [scriptblock]$Block
    )

    Write-Host ""
    Write-Host "== $Name ==" -ForegroundColor Cyan
    & $Block
}

for ($i = 1; $i -le $Repeat; $i++) {
    Write-Host ""
    Write-Host "### Garmin SCL harness run $i / $Repeat ###" -ForegroundColor Green

    Invoke-Step "Static validation" {
        & (Join-Path $ProjectRoot "scripts/static-check.ps1") -ProjectRoot $ProjectRoot
    }

    Invoke-Step "Fixture validation" {
        & (Join-Path $ProjectRoot "scripts/validate-fixtures.ps1") -ProjectRoot $ProjectRoot
    }

    Invoke-Step "Scenario validation" {
        & (Join-Path $ProjectRoot "scripts/validate-scenarios.ps1") -ProjectRoot $ProjectRoot
    }

    if ($WithSdk) {
        Invoke-Step "SDK discovery" {
            & (Join-Path $ProjectRoot "scripts/check-sdk.ps1") -ProjectRoot $ProjectRoot
        }

        Invoke-Step "Connect IQ build" {
            if (-not $env:CIQ_HOME) {
                throw "CIQ_HOME is not set."
            }

            $monkeyc = Join-Path $env:CIQ_HOME "bin\monkeyc.bat"
            if (-not (Test-Path $monkeyc -PathType Leaf)) {
                throw "monkeyc.bat not found: $monkeyc"
            }

            $developerKey = Join-Path $ProjectRoot "developer_key.der"
            if (-not (Test-Path $developerKey -PathType Leaf)) {
                throw "developer_key.der is missing. Keep the Garmin developer key local only."
            }

            $buildDir = Join-Path $ProjectRoot "build"
            New-Item -ItemType Directory -Force -Path $buildDir | Out-Null
            & $monkeyc -f (Join-Path $ProjectRoot "monkey.jungle") -d $Device -o (Join-Path $buildDir "garmin-scl-$Device.prg") -y $developerKey
        }
    }
}

Write-Host ""
Write-Host "Garmin SCL harness passed" -ForegroundColor Green
