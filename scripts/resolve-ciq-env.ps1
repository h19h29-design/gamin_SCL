param(
    [switch]$EmitPowerShell
)

$ErrorActionPreference = "Stop"

function Find-JavaHome {
    $machineJavaHome = [Environment]::GetEnvironmentVariable("JAVA_HOME", "Machine")
    $userJavaHome = [Environment]::GetEnvironmentVariable("JAVA_HOME", "User")
    foreach ($candidate in @($env:JAVA_HOME, $userJavaHome, $machineJavaHome)) {
        if ($candidate -and (Test-Path (Join-Path $candidate "bin\java.exe") -PathType Leaf)) {
            return $candidate
        }
    }

    $roots = @(
        "C:\Program Files\Eclipse Adoptium",
        "C:\Program Files\Java",
        "C:\Program Files\Microsoft",
        "C:\Program Files\Microsoft\jdk-*"
    )

    foreach ($root in $roots) {
        if (Test-Path $root) {
            $java = Get-ChildItem $root -Recurse -Filter "java.exe" -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName -match "\\bin\\java\.exe$" } |
                Select-Object -First 1
            if ($java) {
                return (Split-Path (Split-Path $java.FullName -Parent) -Parent)
            }
        }
    }

    return $null
}

function Find-CiqHome {
    $cfgCandidates = @(
        (Join-Path $env:APPDATA "Garmin\ConnectIQ\current-sdk.cfg"),
        (Join-Path $env:LOCALAPPDATA "Garmin\ConnectIQ\current-sdk.cfg")
    )

    foreach ($cfg in $cfgCandidates) {
        if (Test-Path $cfg -PathType Leaf) {
            $path = (Get-Content $cfg -Raw).Trim()
            if ($path -and (Test-Path (Join-Path $path "bin\monkeyc.bat") -PathType Leaf)) {
                return $path
            }
        }
    }

    if ($env:CIQ_HOME -and (Test-Path (Join-Path $env:CIQ_HOME "bin\monkeyc.bat") -PathType Leaf)) {
        return $env:CIQ_HOME
    }

    $roots = @(
        (Join-Path $env:APPDATA "Garmin\ConnectIQ"),
        (Join-Path $env:LOCALAPPDATA "Garmin\ConnectIQ"),
        "C:\Garmin\ConnectIQ",
        "C:\Program Files\Garmin\ConnectIQ",
        "C:\Program Files (x86)\Garmin\ConnectIQ"
    )

    foreach ($root in $roots) {
        if (Test-Path $root) {
            $monkeyc = Get-ChildItem $root -Recurse -Filter "monkeyc.bat" -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($monkeyc) {
                return (Split-Path (Split-Path $monkeyc.FullName -Parent) -Parent)
            }
        }
    }

    return $null
}

$javaHome = Find-JavaHome
$ciqHome = Find-CiqHome

if ($EmitPowerShell) {
    if ($javaHome) {
        Write-Output "`$env:JAVA_HOME = '$javaHome'"
        Write-Output "`$env:Path = '$javaHome\bin;' + `$env:Path"
    }
    if ($ciqHome) {
        Write-Output "`$env:CIQ_HOME = '$ciqHome'"
        Write-Output "`$env:Path = '$ciqHome\bin;' + `$env:Path"
    }
    return
}

[PSCustomObject]@{
    JavaHome = $javaHome
    CiqHome = $ciqHome
    JavaFound = [bool]$javaHome
    CiqFound = [bool]$ciqHome
}
