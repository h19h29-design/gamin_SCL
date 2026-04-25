param(
    [int]$Port = 8787,
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"
$baseUrl = "http://127.0.0.1:$Port"
$groupId = "mockhanriver"
$viewKey = "mockviewkey"
$shareKey = "mocksharekey"
$outLog = Join-Path $ProjectRoot "build\api-server.out.log"
$errLog = Join-Path $ProjectRoot "build\api-server.err.log"
$storePath = Join-Path $ProjectRoot "build\api-validation-store.db"
$serverScript = Join-Path $ProjectRoot "backend\server.mjs"
$script:ApiNowMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
New-Item -ItemType Directory -Force -Path (Join-Path $ProjectRoot "build") | Out-Null
if (Test-Path $storePath) {
    Remove-Item -LiteralPath $storePath -Force
}
foreach ($sidecar in @("$storePath-shm", "$storePath-wal")) {
    if (Test-Path $sidecar) {
        Remove-Item -LiteralPath $sidecar -Force
    }
}

function Start-ApiServer {
    $previousDataPath = $env:SCL_DATA_PATH
    $previousNowMs = $env:SCL_NOW_MS
    $env:SCL_DATA_PATH = $storePath
    $env:SCL_NOW_MS = [string]$script:ApiNowMs
    try {
        return Start-Process `
            -FilePath "node" `
            -ArgumentList @("`"$serverScript`"") `
            -WorkingDirectory $ProjectRoot `
            -WindowStyle Hidden `
            -RedirectStandardOutput $outLog `
            -RedirectStandardError $errLog `
            -PassThru
    }
    finally {
        $env:SCL_DATA_PATH = $previousDataPath
        $env:SCL_NOW_MS = $previousNowMs
    }
}

function Wait-ApiReady {
    $ready = $false
    for ($i = 0; $i -lt 30; $i += 1) {
        try {
            $health = Invoke-RestMethod -Uri "$baseUrl/health" -Method Get -TimeoutSec 2
            if ($health.ok -eq $true) {
                if ($health.store.driver -ne "sqlite") {
                    throw "health endpoint did not report sqlite store."
                }
                if ($health.store.schemaVersion -ne 1) {
                    throw "health endpoint did not report schema version."
                }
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
}

$server = Start-ApiServer

try {
    Wait-ApiReady

    $created = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/groups" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            groupName = "QA Ride"
            durationMinutes = 240
        } | ConvertTo-Json)

    if (-not $created.groupId -or -not $created.inviteUrl -or -not $created.garmin.accessKey) {
        throw "group creation did not return invite and garmin settings."
    }

    $invite = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$($created.groupId)/invite?key=$($created.garmin.accessKey)" -Method Get
    if ($invite.groupId -ne $created.groupId) {
        throw "invite endpoint did not return created group."
    }

    try {
        Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/notarealgroup/invite?key=missing" -Method Get | Out-Null
        throw "unknown group invite returned success."
    }
    catch {
        if ($_.Exception.Response.StatusCode.value__ -ne 404) {
            throw
        }
    }

    if ($server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force
        $server.WaitForExit()
    }
    $server = Start-ApiServer
    Wait-ApiReady

    $persistedInvite = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$($created.groupId)/invite?key=$($created.garmin.accessKey)" -Method Get
    if ($persistedInvite.groupId -ne $created.groupId) {
        throw "created group did not survive API server restart."
    }

    $expiring = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/groups" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            groupName = "Expiring Ride"
            durationMinutes = 1
        } | ConvertTo-Json)

    $script:ApiNowMs += 2 * 60 * 1000
    if ($server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force
        $server.WaitForExit()
    }
    $server = Start-ApiServer
    Wait-ApiReady

    try {
        Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$($expiring.groupId)/invite?key=$($expiring.garmin.accessKey)" -Method Get | Out-Null
        throw "expired group invite returned success."
    }
    catch {
        if ($_.Exception.Response.StatusCode.value__ -ne 410) {
            throw
        }
    }

    $cleanup = Invoke-RestMethod -Uri "$baseUrl/v1/scl/admin/cleanup" -Method Post
    if ($cleanup.removedGroups -lt 1) {
        throw "cleanup did not remove expired group."
    }

    try {
        Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$groupId/viewer" -Method Get | Out-Null
        throw "viewer endpoint allowed missing access key."
    }
    catch {
        if ($_.Exception.Response.StatusCode.value__ -ne 401) {
            throw
        }
    }

    $viewer = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$groupId/viewer?key=$viewKey" -Method Get
    if ($viewer.viewerMode -ne "view_only") {
        throw "viewer endpoint did not return view_only."
    }
    if (@($viewer.riders).Count -lt 1) {
        throw "viewer endpoint returned no riders."
    }

    $session = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/groups/$groupId/share-session?key=$shareKey" `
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

    $shortSession = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/groups/$groupId/share-session?key=$shareKey" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            displayName = "Expired QA Rider"
            durationMinutes = 1
            batteryMode = "normal"
        } | ConvertTo-Json)

    $sync = Invoke-RestMethod `
        -Uri "$baseUrl/v1/scl/location-sync" `
        -Method Post `
        -ContentType "application/json" `
        -Body (@{
            groupId = $groupId
            riderId = $session.riderId
            shareSessionId = $session.shareSessionId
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

    $script:ApiNowMs += 2 * 60 * 1000
    if ($server -and -not $server.HasExited) {
        Stop-Process -Id $server.Id -Force
        $server.WaitForExit()
    }
    $server = Start-ApiServer
    Wait-ApiReady

    try {
        Invoke-RestMethod `
            -Uri "$baseUrl/v1/scl/location-sync" `
            -Method Post `
            -ContentType "application/json" `
            -Body (@{
                groupId = $groupId
                riderId = $shortSession.riderId
                shareSessionId = $shortSession.shareSessionId
                displayName = "Expired QA Rider"
                source = "mobile-web"
                timestamp = (Get-Date).ToUniversalTime().ToString("o")
                location = @{
                    lat = 37.5666
                    lng = 126.9782
                    speedMps = 0
                    headingDegrees = 0
                }
                clientSyncId = [guid]::NewGuid().ToString()
            } | ConvertTo-Json -Depth 5) | Out-Null
        throw "expired share session upload returned success."
    }
    catch {
        if ($_.Exception.Response.StatusCode.value__ -ne 410) {
            throw
        }
    }

    $locations = Invoke-RestMethod -Uri "$baseUrl/v1/scl/groups/$groupId/locations?key=$viewKey" -Method Get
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
