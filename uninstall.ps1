#requires -Version 5.1
<#
.SYNOPSIS
  Uninstalls Command Prompt (Kids) for the current user.

.PARAMETER InstallDir
  Folder that contains cmdk.exe. Default: %LOCALAPPDATA%\Programs\Command Prompt (Kids)

.PARAMETER RemoveConfig
  Also delete %APPDATA%\cmdkids (settings and any saved API key).
#>
[CmdletBinding()]
param(
    [string]$InstallDir = '',
    [switch]$RemoveConfig
)

$ErrorActionPreference = 'SilentlyContinue'

if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\Command Prompt (Kids)'
}
$InstallDir = [System.IO.Path]::GetFullPath($InstallDir)

# Start Menu and desktop shortcuts.
$programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
foreach ($name in @('Command Prompt (Kids)', 'cmdk', 'console', 'terminal', 'cmd')) {
    Remove-Item -LiteralPath (Join-Path $programs ($name + '.lnk')) -Force
}
$desktop = [Environment]::GetFolderPath('Desktop')
if ($desktop) {
    Remove-Item -LiteralPath (Join-Path $desktop 'Command Prompt (Kids).lnk') -Force
}

# App Paths.
foreach ($exeName in @('cmdk.exe', 'console.exe', 'terminal.exe', 'cmd.exe')) {
    Remove-Item -Path ('HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\' + $exeName) -Recurse -Force
}

# User PATH.
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($userPath) {
    $kept = @($userPath -split ';' | Where-Object { $_ -and ($_.TrimEnd('\') -ine $InstallDir.TrimEnd('\')) })
    [Environment]::SetEnvironmentVariable('Path', ($kept -join ';'), 'User')
}

# Installed files.
foreach ($file in @('cmdk.exe', 'console.exe', 'terminal.exe', 'cmd.exe', 'uninstall.ps1')) {
    Remove-Item -LiteralPath (Join-Path $InstallDir $file) -Force
}
if (Test-Path -LiteralPath $InstallDir) {
    $remaining = @(Get-ChildItem -LiteralPath $InstallDir -Force)
    if ($remaining.Count -eq 0) { Remove-Item -LiteralPath $InstallDir -Force }
}

if ($RemoveConfig) {
    Remove-Item -LiteralPath (Join-Path $env:APPDATA 'cmdkids') -Recurse -Force
    Write-Host 'Removed settings from %APPDATA%\cmdkids'
}

Write-Host 'Command Prompt (Kids) was uninstalled.'
