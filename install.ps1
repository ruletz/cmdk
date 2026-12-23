#requires -Version 5.1
<#
.SYNOPSIS
  Installs Command Prompt (Kids) for the current user.

.DESCRIPTION
  Copies cmdk.exe into a per-user folder, creates console.exe and terminal.exe
  aliases plus Start Menu shortcuts named "Command Prompt (Kids)", "cmdk",
  "console" and "terminal", registers App Paths in HKCU and adds the install
  folder to the user PATH. No administrator rights are needed.

.PARAMETER InstallDir
  Target folder. Default: %LOCALAPPDATA%\Programs\Command Prompt (Kids)

.PARAMETER ExePath
  The cmdk.exe to install. Default: cmdk.exe next to this script.

.PARAMETER NoPathUpdate
  Do not add the install folder to the user PATH.

.PARAMETER NoDesktopShortcut
  Do not create the desktop shortcut.
#>
[CmdletBinding()]
param(
    [string]$InstallDir = '',
    [string]$ExePath = '',
    [switch]$NoPathUpdate,
    [switch]$NoDesktopShortcut
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    $InstallDir = Join-Path $env:LOCALAPPDATA 'Programs\Command Prompt (Kids)'
}
if ([string]::IsNullOrWhiteSpace($ExePath)) {
    $ExePath = Join-Path $PSScriptRoot 'cmdk.exe'
}
if (-not (Test-Path -LiteralPath $ExePath -PathType Leaf)) {
    throw "cmdk.exe was not found at '$ExePath'. Run this script from the folder that contains cmdk.exe, or pass -ExePath."
}

$InstallDir = [System.IO.Path]::GetFullPath($InstallDir)
$ExePath = [System.IO.Path]::GetFullPath($ExePath)
$targetExe = Join-Path $InstallDir 'cmdk.exe'

Write-Host "Installing Command Prompt (Kids) to $InstallDir"
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
Copy-Item -LiteralPath $ExePath -Destination $targetExe -Force

# console.exe and terminal.exe are hard links (or copies) of the same binary, so Win+R
# and Windows Search both understand those names.
foreach ($alias in @('console', 'terminal')) {
    $dest = Join-Path $InstallDir ($alias + '.exe')
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }
    try {
        New-Item -ItemType HardLink -Path $dest -Target $targetExe -ErrorAction Stop | Out-Null
    } catch {
        Copy-Item -LiteralPath $targetExe -Destination $dest -Force
    }
}

# Ship the uninstaller alongside the app when it is available.
$uninstaller = Join-Path $PSScriptRoot 'uninstall.ps1'
if (Test-Path -LiteralPath $uninstaller) {
    Copy-Item -LiteralPath $uninstaller -Destination (Join-Path $InstallDir 'uninstall.ps1') -Force
}

# Start Menu shortcuts: these exact names are what Windows Search indexes.
$programs = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
New-Item -ItemType Directory -Path $programs -Force | Out-Null
$shell = New-Object -ComObject WScript.Shell

# Sets the "Run as administrator" flag in a .lnk file (ShellLinkHeader LinkFlags bit 0x20).
function Set-RunAsAdmin([string]$shortcutPath) {
    $bytes = [System.IO.File]::ReadAllBytes($shortcutPath)
    if ($bytes.Length -gt 0x16) {
        $bytes[0x15] = [byte]($bytes[0x15] -bor 0x20)
        [System.IO.File]::WriteAllBytes($shortcutPath, $bytes)
    }
}

$shortcutNames = @('Command Prompt (Kids)', 'cmdk', 'console', 'terminal', 'cmd')
foreach ($name in $shortcutNames) {
    $shortcutPath = Join-Path $programs ($name + '.lnk')
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $targetExe
    $shortcut.WorkingDirectory = $env:USERPROFILE
    $shortcut.Description = 'Command Prompt (Kids) - type cmd commands in plain English (runs as administrator)'
    $shortcut.IconLocation = (Join-Path $env:SystemRoot 'System32\cmd.exe') + ',0'
    $shortcut.Save()
    Set-RunAsAdmin $shortcutPath
}
Write-Host 'Start Menu shortcuts created (Run as administrator): Command Prompt (Kids), cmdk, console, terminal, cmd'

if (-not $NoDesktopShortcut) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    if ($desktop -and (Test-Path -LiteralPath $desktop)) {
        $desktopLnk = Join-Path $desktop 'Command Prompt (Kids).lnk'
        $shortcut = $shell.CreateShortcut($desktopLnk)
        $shortcut.TargetPath = $targetExe
        $shortcut.WorkingDirectory = $env:USERPROFILE
        $shortcut.Description = 'Command Prompt (Kids) - type cmd commands in plain English (runs as administrator)'
        $shortcut.IconLocation = (Join-Path $env:SystemRoot 'System32\cmd.exe') + ',0'
        $shortcut.Save()
        Set-RunAsAdmin $desktopLnk
    }
}

# Per-user App Paths make Win+R and the Start menu understand cmdk, console and terminal.
foreach ($exeName in @('cmdk.exe', 'console.exe', 'terminal.exe')) {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\' + $exeName
    New-Item -Path $key -Force | Out-Null
    Set-ItemProperty -Path $key -Name '(default)' -Value (Join-Path $InstallDir $exeName)
    Set-ItemProperty -Path $key -Name 'Path' -Value $InstallDir
}

if (-not $NoPathUpdate) {
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($null -eq $userPath) { $userPath = '' }
    $parts = @($userPath -split ';' | Where-Object { $_ -and $_.Trim() -ne '' })
    $already = $false
    foreach ($p in $parts) {
        if ($p.TrimEnd('\') -ieq $InstallDir.TrimEnd('\')) { $already = $true; break }
    }
    if (-not $already) {
        $newPath = (($parts + $InstallDir) -join ';')
        [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
        Write-Host 'Added the install folder to your user PATH (open a new terminal to use it).'
    }
}

Write-Host ''
Write-Host 'Command Prompt (Kids) is installed.'
Write-Host '  Search Windows for: cmdk, cmd, console, terminal or Command Prompt (Kids)'
Write-Host '  Or press Win+R and type: cmdk   (also: console, terminal; cmd is Windows Search only)'
Write-Host '  First launch in a terminal shows a short setup (free keyless model is the default).'
Write-Host '  Config is stored in %APPDATA%\cmdkids\config.json; API keys are only sent to the endpoint you choose.'
