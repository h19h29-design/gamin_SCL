param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
)

$ErrorActionPreference = "Stop"

function Assert-Path {
    param(
        [string]$RelativePath,
        [string]$Kind = "Any"
    )

    $path = Join-Path $ProjectRoot $RelativePath
    if ($Kind -eq "Container") {
        if (-not (Test-Path $path -PathType Container)) {
            throw "Missing required directory: $RelativePath"
        }
        return
    }

    if ($Kind -eq "Leaf") {
        if (-not (Test-Path $path -PathType Leaf)) {
            throw "Missing required file: $RelativePath"
        }
        return
    }

    if (-not (Test-Path $path)) {
        throw "Missing required path: $RelativePath"
    }
}

Write-Host "Static validation started: $ProjectRoot"

@(
    "manifest.xml",
    "monkey.jungle",
    "source",
    "resources",
    "fixtures/group-location",
    "docs",
    "README.md",
    "CHANGELOG.md",
    "ROADMAP.md"
) | ForEach-Object {
    $kind = if ($_ -match "\.[A-Za-z0-9]+$") { "Leaf" } else { "Container" }
    Assert-Path -RelativePath $_ -Kind $kind
}

[xml]$manifest = Get-Content (Join-Path $ProjectRoot "manifest.xml") -Raw
$namespace = New-Object System.Xml.XmlNamespaceManager($manifest.NameTable)
$namespace.AddNamespace("iq", "http://www.garmin.com/xml/connectiq")
$products = @($manifest.SelectNodes("//iq:product", $namespace) | ForEach-Object { $_.GetAttribute("id") })
$requiredProducts = @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")
foreach ($product in $requiredProducts) {
    if ($products -notcontains $product) {
        throw "manifest.xml missing product: $product"
    }
}

$mcFiles = @(Get-ChildItem (Join-Path $ProjectRoot "source") -Recurse -Filter "*.mc")
if ($mcFiles.Count -eq 0) {
    throw "No Monkey C source files found."
}

$forbiddenPatterns = @(
    "apiKey\s*=",
    "password\s*=",
    "secret\s*=",
    "token\s*=",
    "System\.println"
)

foreach ($file in $mcFiles) {
    $content = Get-Content $file.FullName -Raw
    foreach ($pattern in $forbiddenPatterns) {
        if ($content -match $pattern) {
            throw "Forbidden pattern '$pattern' found in $($file.FullName)"
        }
    }
}

$requiredSourceHints = @(
    "class AppState",
    "class MapModeRenderer",
    "class TargetDistanceRenderer",
    "class SettingsStore",
    "class MockGroupLocationClient",
    "module GeoMath"
)

$allSource = ($mcFiles | ForEach-Object { Get-Content $_.FullName -Raw }) -join "`n"
foreach ($hint in $requiredSourceHints) {
    if ($allSource -notmatch [regex]::Escape($hint)) {
        throw "Missing source structure: $hint"
    }
}

Write-Host "Static validation passed"
