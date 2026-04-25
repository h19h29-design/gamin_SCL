param(
    [int]$Port = 8787,
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"
$baseUrl = "http://127.0.0.1:$Port"
$outLog = Join-Path $ProjectRoot "build\api-server.out.log"
$errLog = Join-Path $ProjectRoot "build\api-server.err.log"
$serverScript = Join-Path $ProjectRoot "backend\server.mjs"
New-Item -ItemType Directory -Force -Path (Join-Path $ProjectRoot "build") | Out-Null

$server = Start-Process `
    -FilePath "node" `
    -ArgumentList @("`"$serverScript`"") `
    -WorkingDirectory $ProjectRoot `
    -WindowStyle Hidden `
    -RedirectStandardOutput $outLog `
    -RedirectStandardError $errLog `
    -PassThru

try {
    $ready = $false
    for ($i = 0; $i -lt 30; $i += 1) {
        try {
            $health = Invoke-RestMethod -Uri "$baseUrl/health" -Method Get -TimeoutSec 2
            if ($health.ok -eq $true) {
                $ready = $true
                break
            }
        }
        catch {
            Start-Sleep -Milliseconds 250
        }
    }

    if (-not $ready) {
        throw "API server did not become ready. $(Get-Content $errLog -Raw)"
    }

    $viewer = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/mock-hanriver/viewer" -Method Get
    if ($viewer.viewerMode -ne "view_only") {
        throw "viewer endpoint did not return view_only."
    }
    if (@($viewer.riders).Count -lt 1) {
        throw "viewer endpoint returned no riders."
    }

    $session = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/groups/mock-hanriver/share-session" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            displayName = "QA Rider"
            durationMinutes = 180
            batteryMode = "battery_saver"
        } | ConvertTo-Json)

    if (-not $session.shareSessionId -or -not $session.riderId) {
        throw "share-session endpoint did not return identifiers."
    }
    if ($session.uploadEverySeconds -lt 30) {
        throw "battery_saver upload interval is too aggressive."
    }

    $sync = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/location-sync" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            groupId = "mock-hanriver"
            riderId = $session.riderId
            displayName = "QA Rider"
            source = "mobile-web"
            timestamp = (Get-Date).ToUniversalTime().ToString("o")
            location = @{
                lat = 37.5666
                lng = 126.9782
                speedMps = 0
                headingDegrees = 0
            }
            clientSyncId = [guid]::NewGuid().ToString()
        } | ConvertTo-Json -Depth 5)

    if ($sync.status -ne "accepted") {
        throw "location-sync did not accept upload."
    }

    $locations = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/mock-hanriver/locations" -Method Get
    $uploaded = @($locations.riders | Where-Object { $_.id -eq $session.riderId })
    if ($uploaded.Count -ne 1) {
        throw "uploaded rider not found in group locations."
    }

    Write-Host "API validation passed"
}
finally {
    if ($server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force
    }
}
