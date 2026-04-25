param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"
$fixtureDir = Join-Path $ProjectRoot "fixtures/group-location"

function Get-DistanceMeters {
    param(
        [double]$Lat1,
        [double]$Lon1,
        [double]$Lat2,
        [double]$Lon2
    )

    $earth = 6371000.0
    $dLat = ($Lat2 - $Lat1) * [Math]::PI / 180.0
    $dLon = ($Lon2 - $Lon1) * [Math]::PI / 180.0
    $rLat1 = $Lat1 * [Math]::PI / 180.0
    $rLat2 = $Lat2 * [Math]::PI / 180.0
    $a = [Math]::Pow([Math]::Sin($dLat / 2), 2) + [Math]::Cos($rLat1) * [Math]::Cos($rLat2) * [Math]::Pow([Math]::Sin($dLon / 2), 2)
    $c = 2 * [Math]::Atan2([Math]::Sqrt($a), [Math]::Sqrt(1 - $a))
    return $earth * $c
}

foreach ($file in Get-ChildItem $fixtureDir -Filter "*.json") {
    $case = Get-Content $file.FullName -Raw | ConvertFrom-Json
    Write-Host "Validating scenario: $($case.caseId)"

    $visibleRiders = @($case.riders | Where-Object { $_.ageSeconds -lt 120 })
    if ($case.settings.showFriends -eq $false -or $case.settings.displayMode -eq "off") {
        $visibleRiders = @()
    }

    if ($visibleRiders.Count -lt $case.expected.minimumVisibleRiders) {
        throw "$($case.caseId): fewer visible riders than expected."
    }

    if ($case.expected.targetState -eq "show_distance") {
        if ($null -eq $case.ownPosition) {
            throw "$($case.caseId): target distance scenario needs ownPosition."
        }

        $target = @($case.riders | Where-Object { $_.id -eq $case.settings.targetRiderId })[0]
        if ($null -eq $target) {
            throw "$($case.caseId): targetRiderId has no matching rider."
        }

        $distance = Get-DistanceMeters `
            -Lat1 $case.ownPosition.lat `
            -Lon1 $case.ownPosition.lon `
            -Lat2 $target.lat `
            -Lon2 $target.lon

        if ($distance -le 0 -or $distance -gt 2000) {
            throw "$($case.caseId): distance is outside MVP range. distance=$distance"
        }
    }

    if ($case.sync.state -in @("timeout", "no_gps", "no_phone", "server_error") -and $case.expected.mapState -ne "degraded") {
        throw "$($case.caseId): degraded sync state should expect degraded mapState."
    }

    if ($case.settings.showFriends -eq $false -and $case.expected.mapState -ne "friends_hidden") {
        throw "$($case.caseId): showFriends=false should expect friends_hidden mapState."
    }

    if ($case.settings.displayMode -eq "off" -and $case.expected.mapState -ne "off") {
        throw "$($case.caseId): displayMode=off should expect off mapState."
    }
}

Write-Host "Scenario validation passed"
