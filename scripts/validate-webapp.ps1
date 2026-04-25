param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

$required = @(
    "webapp/index.html",
    "webapp/styles.css",
    "webapp/app.js",
    "fixtures/mobile-web/team_view_only.json",
    "fixtures/mobile-web/share_and_view.json"
)

foreach ($relative in $required) {
    $path = Join-Path $ProjectRoot $relative
    if (-not (Test-Path $path -PathType Leaf)) {
        throw "Missing webapp artifact: $relative"
    }
}

$html = Get-Content (Join-Path $ProjectRoot "webapp/index.html") -Raw
foreach ($needle in @("teamCanvas", "viewButton", "shareButton", "batteryButton", "createGroupButton", "inviteLink", "shareLink", "garminSetup")) {
    if ($html -notmatch $needle) {
        throw "webapp/index.html missing required control: $needle"
    }
}

$js = Get-Content (Join-Path $ProjectRoot "webapp/app.js") -Raw
foreach ($needle in @("state.viewing", "state.sharing", "batterySaver", "distanceMeters", "createGroup", "copyText")) {
    if ($js -notmatch [regex]::Escape($needle)) {
        throw "webapp/app.js missing behavior: $needle"
    }
}

foreach ($file in Get-ChildItem (Join-Path $ProjectRoot "fixtures/mobile-web") -Filter "*.json") {
    $fixture = Get-Content $file.FullName -Raw | ConvertFrom-Json
    $expectedName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
    if ($fixture.caseId -ne $expectedName) {
        throw "$($file.Name): caseId must match file name."
    }
    if ($fixture.expected.requiresLogin -ne $false) {
        throw "$($file.Name): mobile MVP must not require login."
    }
    if ($fixture.expected.defaultRefreshSeconds -lt 10) {
        throw "$($file.Name): refresh interval is too aggressive for battery."
    }
}

Write-Host "Mobile webapp validation passed"
