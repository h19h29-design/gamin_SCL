param(
    [int]$Repeat = 1,
    [switch]$WithSdk,
    [switch]$WithSimulator,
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

    Invoke-Step "Mobile webapp validation" {
        & (Join-Path $ProjectRoot "scripts/validate-webapp.ps1") -ProjectRoot $ProjectRoot
    }

    Invoke-Step "API validation" {
        & (Join-Path $ProjectRoot "scripts/validate-api.ps1") -ProjectRoot $ProjectRoot
    }

    Invoke-Step "Deployment config validation" {
        & (Join-Path $ProjectRoot "scripts/validate-deploy-config.ps1") -ProjectRoot $ProjectRoot
    }

    if ($WithSdk) {
        Invoke-Step "SDK discovery" {
            & (Join-Path $ProjectRoot "scripts/check-sdk.ps1") -ProjectRoot $ProjectRoot
        }

        Invoke-Step "Connect IQ build" {
            & (Join-Path $ProjectRoot "scripts/build-ciq.ps1") -Device $Device
        }
    }

    if ($WithSimulator) {
        Invoke-Step "Simulator smoke" {
            & (Join-Path $ProjectRoot "scripts/smoke-simulator.ps1") -Device $Device
        }
    }
}

Write-Host ""
Write-Host "Garmin SCL harness passed" -ForegroundColor Green
