<#
.SYNOPSIS
    Uninstall ai-desktop-proxy-launcher scripts and shortcuts cleanly.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Continue"

$InstallDir = Join-Path $env:LOCALAPPDATA "Programs\ai-desktop-proxy-launcher"
$Shortcuts = @(
    "$env:USERPROFILE\Desktop\Antigravity (No-TUN).lnk",
    "$env:USERPROFILE\Desktop\Claude (No-TUN).lnk",
    "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Antigravity (No-TUN).lnk",
    "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Claude (No-TUN).lnk"
)

foreach ($lnk in $Shortcuts) {
    if (Test-Path $lnk) {
        Remove-Item $lnk -Force
        Write-Host "[Removed] $lnk" -ForegroundColor Green
    }
}

if (Test-Path $InstallDir) {
    Remove-Item $InstallDir -Recurse -Force
    Write-Host "[Removed] $InstallDir" -ForegroundColor Green
}

Write-Host "Uninstall complete. No registry keys or global environment variables were modified." -ForegroundColor Cyan
