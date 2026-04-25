param(
    [string]$Device = "edge840",
    [string]$OutputDir = "build",
    [string]$DeveloperKey = "",
    [string]$JavaMaxHeap = "512m"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$resolved = & (Join-Path $ProjectRoot "scripts\resolve-ciq-env.ps1")

if (-not $resolved.JavaFound) {
    throw "Java not found. Install JDK 17+ or set JAVA_HOME."
}

if (-not $resolved.CiqFound) {
    throw "Connect IQ SDK not found. Use SDK Manager, set active SDK, then rerun."
}

$env:JAVA_HOME = $resolved.JavaHome
$env:CIQ_HOME = $resolved.CiqHome
$env:Path = "$($resolved.JavaHome)\bin;$($resolved.CiqHome)\bin;$env:Path"

if ([string]::IsNullOrWhiteSpace($DeveloperKey)) {
    $candidateKeys = @(
        (Join-Path $ProjectRoot "developer_key.der"),
        (Join-Path $env:USERPROFILE "Garmin\developer_key.der"),
        (Join-Path $env:USERPROFILE ".garmin\developer_key.der"),
        (Join-Path $env:APPDATA "Garmin\ConnectIQ\developer_key.der")
    )

    foreach ($candidate in $candidateKeys) {
        if (Test-Path $candidate -PathType Leaf) {
            $DeveloperKey = $candidate
            break
        }
    }
}

if ([string]::IsNullOrWhiteSpace($DeveloperKey) -or -not (Test-Path $DeveloperKey -PathType Leaf)) {
    throw "developer_key.der not found. Generate one with VS Code Monkey C extension or SDK tools, then pass -DeveloperKey."
}

$outDir = Join-Path $ProjectRoot $OutputDir
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outFile = Join-Path $outDir "garmin-scl-$Device.prg"

$oldErrorActionPreference = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$javaExe = Join-Path $env:JAVA_HOME "bin\java.exe"
$monkeybrainsJar = Join-Path $env:CIQ_HOME "bin\monkeybrains.jar"
$buildOutput = & $javaExe `
    "-Xms64m" `
    "-Xmx$JavaMaxHeap" `
    "-Dfile.encoding=UTF-8" `
    "-Dapple.awt.UIElement=true" `
    "-cp" `
    $monkeybrainsJar `
    "com.garmin.monkeybrains.Monkeybrains" `
    -f (Join-Path $ProjectRoot "monkey.jungle") `
    -d $Device `
    -o $outFile `
    -y $DeveloperKey 2>&1
$buildExitCode = $LASTEXITCODE
$ErrorActionPreference = $oldErrorActionPreference

$buildOutput | ForEach-Object { Write-Host $_ }

if ($buildExitCode -ne 0 -or ($buildOutput -match "ERROR:")) {
    throw "Connect IQ build failed for $Device."
}

if (-not (Test-Path $outFile -PathType Leaf)) {
    throw "Connect IQ build did not create output: $outFile"
}

Write-Host "Build output: $outFile"
