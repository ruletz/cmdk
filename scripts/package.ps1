#requires -Version 5.1
<#
.SYNOPSIS
  Builds the Windows release zip and SHA256SUMS.txt in dist\.

.PARAMETER SkipBuild
  Package the existing cmdk.exe without rebuilding.
#>
[CmdletBinding()]
param(
    [string]$Version = '',
    [switch]$SkipBuild
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($Version)) {
    $pkg = Get-Content -LiteralPath (Join-Path $root 'package.blood') -Raw
    if ($pkg -match 'version:\s*"([^"]+)"') {
        $Version = $Matches[1]
    } else {
        throw 'Could not read version from package.blood; pass -Version.'
    }
}

if (-not $SkipBuild) {
    & (Join-Path $PSScriptRoot 'build.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'build failed' }
}

$exe = Join-Path $root 'cmdk.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw "cmdk.exe was not found at $exe. Run scripts\build.ps1 first."
}

$name = "cmdkids-$Version-windows-x86_64"
$dist = Join-Path $root 'dist'
$stageRoot = Join-Path $dist 'stage'
$stage = Join-Path $stageRoot $name
$zip = Join-Path $dist ($name + '.zip')

if (Test-Path -LiteralPath $stageRoot) { Remove-Item -LiteralPath $stageRoot -Recurse -Force }
if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
New-Item -ItemType Directory -Path $stage -Force | Out-Null

$files = @('cmdk.exe', 'install.ps1', 'uninstall.ps1', 'README.md', 'LICENSE', 'THIRD-PARTY-NOTICES.txt')
foreach ($file in $files) {
    $src = Join-Path $root $file
    if (-not (Test-Path -LiteralPath $src -PathType Leaf)) { throw "Missing release file: $src" }
    Copy-Item -LiteralPath $src -Destination (Join-Path $stage $file) -Force
}

# The README in the zip shows the demo GIF, so ship it next to the README too.
$demo = Join-Path $root 'docs\demo.gif'
if (Test-Path -LiteralPath $demo -PathType Leaf) {
    New-Item -ItemType Directory -Path (Join-Path $stage 'docs') -Force | Out-Null
    Copy-Item -LiteralPath $demo -Destination (Join-Path $stage 'docs\demo.gif') -Force
}

Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
$hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
$sumLines = @($hash + '  ' + (Split-Path -Leaf $zip))

# The MSI is the real installer/setup: files, shortcuts (Run as administrator), App Paths.
$env:PATH = (Join-Path $env:USERPROFILE '.dotnet\tools') + ';' + $env:PATH
if (-not (Get-Command wix -ErrorAction SilentlyContinue)) {
    throw 'wix (WiX Toolset 5) is required to build the MSI. Run: dotnet tool install --global wix --version 5.0.2'
}
$msi = Join-Path $dist ("cmdkids-$Version-x64.msi")
if (Test-Path -LiteralPath $msi) { Remove-Item -LiteralPath $msi -Force }
& wix build (Join-Path $root 'installer\Product.wxs') -arch x64 -o $msi
if ($LASTEXITCODE -ne 0) { throw 'wix build failed' }
$msiHash = (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash.ToLowerInvariant()
$sumLines += ($msiHash + '  ' + (Split-Path -Leaf $msi))

$sums = Join-Path $dist 'SHA256SUMS.txt'
Set-Content -LiteralPath $sums -Value $sumLines -Encoding ASCII

Remove-Item -LiteralPath $stageRoot -Recurse -Force
Write-Host "Packaged $zip"
Write-Host "SHA256 $hash"
Write-Host "Packaged $msi"
Write-Host "SHA256 $msiHash"
