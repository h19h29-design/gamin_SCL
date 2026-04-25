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
$caseIds = @{}

foreach ($file in $files) {
    Write-Host "Validating fixture: $($file.Name)"
    $json = Get-Content $file.FullName -Raw | ConvertFrom-Json

    foreach ($field in @("caseId", "description", "settings", "sync", "riders", "expected")) {
        if (-not ($json.PSObject.Properties.Name -contains $field)) {
            throw "$($file.Name): missing required field: $field"
        }
    }

    $expectedCaseId = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
    if ($json.caseId -ne $expectedCaseId) {
        throw "$($file.Name): caseId must match file name."
    }

    if ($caseIds.ContainsKey($json.caseId)) {
        throw "$($file.Name): duplicate caseId: $($json.caseId)"
    }
    $caseIds[$json.caseId] = $true

    if ([string]::IsNullOrWhiteSpace($json.description)) {
        throw "$($file.Name): description must not be empty."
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

    if ($json.sync.state -notin @("synced", "empty", "timeout", "no_gps", "no_phone", "server_error", "stale")) {
        throw "$($file.Name): invalid sync.state."
    }

    if ($json.sync.latencyMs -lt 0) {
        throw "$($file.Name): sync.latencyMs must be >= 0."
    }

    if ($json.sync.retryable -eq $true -and -not ($json.sync.PSObject.Properties.Name -contains "retryAfterMs")) {
        throw "$($file.Name): retryable fixture must include retryAfterMs."
    }

    $riderIds = @{}
    foreach ($rider in @($json.riders)) {
        foreach ($field in @("id", "name", "lat", "lon", "speedMps", "headingDeg", "ageSeconds")) {
            if (-not ($rider.PSObject.Properties.Name -contains $field)) {
                throw "$($file.Name): rider missing field: $field"
            }
        }

        if ($riderIds.ContainsKey($rider.id)) {
            throw "$($file.Name): duplicate rider id: $($rider.id)"
        }
        $riderIds[$rider.id] = $true

        if ($rider.lat -lt -90 -or $rider.lat -gt 90) {
            throw "$($file.Name): rider latitude out of range."
        }
        if ($rider.lon -lt -180 -or $rider.lon -gt 180) {
            throw "$($file.Name): rider longitude out of range."
        }
        if ($rider.speedMps -lt 0 -or $rider.speedMps -gt 30) {
            throw "$($file.Name): rider speedMps out of MVP range."
        }
        if ($rider.headingDeg -lt 0 -or $rider.headingDeg -ge 360) {
            throw "$($file.Name): rider headingDeg out of range."
        }
        if ($rider.ageSeconds -lt 0) {
            throw "$($file.Name): rider ageSeconds must be >= 0."
        }
    }

    if ($json.sync.state -eq "synced" -and $json.expected.mapState -notin @("empty", "friends_hidden", "off")) {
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
