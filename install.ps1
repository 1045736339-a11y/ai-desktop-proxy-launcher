<#
.SYNOPSIS
    Install No-TUN proxy-injecting shortcuts for Google Antigravity and/or Claude Desktop on Windows.
.DESCRIPTION
    Copies launch-with-proxy.vbs to %LOCALAPPDATA%\Programs\ai-desktop-proxy-launcher and creates
    Desktop & Start Menu shortcuts that dynamically read Windows System Proxy and inject proxy
    environment variables only into the launched process tree (no TUN, no global env pollution).
.EXAMPLE
    .\install.ps1
    .\install.ps1 -App Antigravity
    .\install.ps1 -App Claude -CustomPath "D:\Apps\Claude\Claude.exe"
#>
[CmdletBinding()]
param(
    [ValidateSet("All", "Antigravity", "Claude")]
    [string]$App = "All",

    [string]$CustomPath = "",

    [switch]$SkipStartMenu
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\ai-desktop-proxy-launcher"
$SourceVbs  = Join-Path $PSScriptRoot "scripts\launch-with-proxy.vbs"
$TargetVbs  = Join-Path $InstallDir "launch-with-proxy.vbs"
$WScriptExe = Join-Path $env:SystemRoot "System32\wscript.exe"

if (-not (Test-Path $SourceVbs)) {
    throw "Missing source script: $SourceVbs"
}

New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Copy-Item -Path $SourceVbs -Destination $TargetVbs -Force

function Find-AppExecutable {
    param(
        [string]$AppKey,
        [string]$OverridePath
    )
    if ($OverridePath) {
        if (Test-Path $OverridePath) { return (Resolve-Path $OverridePath).Path }
        throw "CustomPath does not exist: $OverridePath"
    }

    $candidates = switch ($AppKey) {
        "antigravity" {
            @(
                "$env:LOCALAPPDATA\Programs\antigravity\Antigravity.exe",
                "$env:ProgramFiles\antigravity\Antigravity.exe"
            )
        }
        "claude" {
            @(
                "$env:LOCALAPPDATA\Microsoft\WindowsApps\claude-desktop.exe",
                "$env:LOCALAPPDATA\AnthropicClaude\claude.exe",
                "$env:LOCALAPPDATA\Programs\Claude\Claude.exe"
            )
        }
    }

    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Find-AppIcon {
    param(
        [string]$AppKey,
        [string]$ExePath
    )
    if ($AppKey -eq "claude") {
        $customIco = "$env:LOCALAPPDATA\OpenAI\Icons\Claude-Orange-Color.ico"
        if (Test-Path $customIco) { return "$customIco,0" }
    }
    return "$ExePath,0"
}

function Install-AppShortcut {
    param(
        [string]$AppKey,
        [string]$DisplayName,
        [string]$ExePath
    )
    $sh = New-Object -ComObject WScript.Shell
    $iconLoc = Find-AppIcon -AppKey $AppKey -ExePath $ExePath
    $workDir = Split-Path -Path $ExePath -Parent

    $shortcutPaths = @("$env:USERPROFILE\Desktop\$DisplayName.lnk")
    if (-not $SkipStartMenu) {
        $shortcutPaths += "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\$DisplayName.lnk"
    }

    $args = "//B `"$TargetVbs`" --app $AppKey"
    if ($CustomPath) {
        $args += " --exe `"$ExePath`""
    }

    foreach ($lnkPath in $shortcutPaths) {
        $lnk = $sh.CreateShortcut($lnkPath)
        $lnk.TargetPath = $WScriptExe
        $lnk.Arguments = $args
        $lnk.WorkingDirectory = $workDir
        $lnk.IconLocation = $iconLoc
        $lnk.Description = "Launch $DisplayName with automatic Windows System Proxy injection (No TUN)"
        $lnk.Save()
        Write-Host "[OK] Created shortcut: $lnkPath" -ForegroundColor Green
    }

    Write-Host "--- Dry-run check ($AppKey) ---" -ForegroundColor Cyan
    if ($CustomPath) {
        & cscript.exe //Nologo $TargetVbs --app $AppKey --exe $ExePath --dry-run
    } else {
        & cscript.exe //Nologo $TargetVbs --app $AppKey --dry-run
    }
}

$targets = if ($App -eq "All") { @("antigravity", "claude") } else { @($App.ToLower()) }
if ($CustomPath -and $targets.Count -gt 1) {
    throw "-CustomPath can only be used with a single -App (Antigravity or Claude)."
}

$installedCount = 0
foreach ($t in $targets) {
    $exe = Find-AppExecutable -AppKey $t -OverridePath $CustomPath
    if (-not $exe) {
        Write-Warning "Skipping '$t': executable not found in default locations. Use -App $t -CustomPath <path> if installed elsewhere."
        continue
    }
    $label = if ($t -eq "antigravity") { "Antigravity (No-TUN)" } else { "Claude (No-TUN)" }
    Install-AppShortcut -AppKey $t -DisplayName $label -ExePath $exe
    $installedCount++
}

if ($installedCount -eq 0) {
    Write-Warning "No shortcuts were created."
    exit 1
}

Write-Host "`nDone! Make sure Windows System Proxy is enabled in your proxy client (no TUN needed)," -ForegroundColor Yellow
Write-Host "fully exit any existing background app instance, and launch via the new shortcut." -ForegroundColor Yellow
