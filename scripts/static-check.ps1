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
$application = $manifest.SelectSingleNode("//iq:application", $namespace)
if ($null -eq $application) {
    throw "manifest.xml missing iq:application."
}

if ($application.GetAttribute("entry") -ne "SclDataFieldApp") {
    throw "manifest.xml application entry must be SclDataFieldApp."
}

$products = @($manifest.SelectNodes("//iq:product", $namespace) | ForEach-Object { $_.GetAttribute("id") })
$requiredProducts = @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")
foreach ($product in $requiredProducts) {
    if ($products -notcontains $product) {
        throw "manifest.xml missing product: $product"
    }
}

$xmlFiles = @(Get-ChildItem (Join-Path $ProjectRoot "resources") -Recurse -Filter "*.xml")
foreach ($xmlFile in $xmlFiles) {
    try {
        [xml](Get-Content $xmlFile.FullName -Raw) | Out-Null
    }
    catch {
        throw "Invalid XML resource: $($xmlFile.FullName). $($_.Exception.Message)"
    }
}

$propertiesPath = Join-Path $ProjectRoot "resources/settings/properties.xml"
$settingsPath = Join-Path $ProjectRoot "resources/settings/settings.xml"
[xml]$propertiesXml = Get-Content $propertiesPath -Raw
[xml]$settingsXml = Get-Content $settingsPath -Raw
$propertyIds = @($propertiesXml.properties.property | ForEach-Object { $_.id })
$settingKeys = @($settingsXml.settings.setting | ForEach-Object { $_.propertyKey -replace "^@Properties\.", "" })
foreach ($settingKey in $settingKeys) {
    if ($propertyIds -notcontains $settingKey) {
        throw "settings.xml references missing property: $settingKey"
    }
}

$jungle = Get-Content (Join-Path $ProjectRoot "monkey.jungle") -Raw
foreach ($resourceDir in @("resources-edge-small", "resources-edge-medium", "resources-edge-large", "resources-edge-xlarge")) {
    if ($jungle -match [regex]::Escape($resourceDir) -and -not (Test-Path (Join-Path $ProjectRoot $resourceDir) -PathType Container)) {
        throw "monkey.jungle references missing resource path: $resourceDir"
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
    if ($content -match "[^\x00-\x7F]") {
        throw "Non-ASCII runtime source string found in $($file.FullName). Keep runtime strings ASCII until SDK build is verified."
    }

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
