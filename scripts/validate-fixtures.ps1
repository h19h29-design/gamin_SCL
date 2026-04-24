param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"
$fixtureDir = Join-Path $ProjectRoot "fixtures/group-location"
$files = @(Get-ChildItem $fixtureDir -Filter "*.json")

if ($files.Count -lt 4) {
    throw "Not enough fixtures. Need at least one happy path and three failure/degraded cases."
}

$failureCases = 0
$happyCases = 0

foreach ($file in $files) {
    Write-Host "Validating fixture: $($file.Name)"
    $json = Get-Content $file.FullName -Raw | ConvertFrom-Json

    foreach ($field in @("caseId", "description", "settings", "sync", "riders", "expected")) {
        if (-not ($json.PSObject.Properties.Name -contains $field)) {
            throw "$($file.Name): missing required field: $field"
        }
    }

    if ($json.settings.displayMode -notin @("map", "target", "off")) {
        throw "$($file.Name): invalid displayMode."
    }

    if ($json.settings.refreshProfile -notin @("fast", "normal", "battery", "timeout", "offline")) {
        throw "$($file.Name): invalid refreshProfile."
    }

    if ($null -ne $json.ownPosition) {
        if ($json.ownPosition.lat -lt -90 -or $json.ownPosition.lat -gt 90) {
            throw "$($file.Name): latitude out of range."
        }
        if ($json.ownPosition.lon -lt -180 -or $json.ownPosition.lon -gt 180) {
            throw "$($file.Name): longitude out of range."
        }
    }

    foreach ($rider in @($json.riders)) {
        foreach ($field in @("id", "name", "lat", "lon", "speedMps", "headingDeg", "ageSeconds")) {
            if (-not ($rider.PSObject.Properties.Name -contains $field)) {
                throw "$($file.Name): rider missing field: $field"
            }
        }
    }

    if ($json.sync.state -eq "synced") {
        $happyCases += 1
    }
    else {
        $failureCases += 1
    }
}

if ($happyCases -lt 1) {
    throw "No happy path fixture found."
}

if ($failureCases -lt 3) {
    throw "Need at least three failure/degraded fixtures."
}

Write-Host "Fixture validation passed: happy=$happyCases degraded=$failureCases"
