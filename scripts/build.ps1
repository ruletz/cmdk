#requires -Version 5.1
<#
.SYNOPSIS
  Checks, tests and builds cmdk.exe with Blood.

.PARAMETER SkipTests
  Only run blood check and blood build.
#>
[CmdletBinding()]
param([switch]$SkipTests)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot

function Add-PathIfExists([string]$dir) {
    if ($dir -and (Test-Path -LiteralPath $dir)) {
        $env:PATH = $dir + ';' + $env:PATH
    }
}

# Blood is often installed per-user. Also find Clang/lld-link from Visual Studio or LLVM.
Add-PathIfExists (Join-Path $env:LOCALAPPDATA 'Programs\Blood\bin')
Add-PathIfExists (Join-Path $env:LOCALAPPDATA 'Programs\Blood')
Add-PathIfExists (Join-Path $env:USERPROFILE '.blood\bin')
foreach ($base in @(
        'C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Tools\Llvm\x64\bin',
        'C:\Program Files\Microsoft Visual Studio\2022\BuildTools\VC\Tools\Llvm\x64\bin',
        'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Tools\Llvm\x64\bin',
        'C:\Program Files\Microsoft Visual Studio\18\Community\VC\Tools\Llvm\x64\bin',
        'C:\Program Files\LLVM\bin')) {
    Add-PathIfExists $base
}

$blood = Get-Command blood -ErrorAction SilentlyContinue
if (-not $blood) {
    throw 'blood was not found. Install it from https://github.com/anomalyco/blood and reopen your terminal.'
}

Push-Location $root
try {
    & blood check
    if ($LASTEXITCODE -ne 0) { throw 'blood check failed' }
    if (-not $SkipTests) {
        & blood test
        if ($LASTEXITCODE -ne 0) { throw 'blood test failed' }
    }
    & blood build cmdkids.main -o cmdk.exe
    if ($LASTEXITCODE -ne 0) { throw 'blood build failed' }
    $exe = Join-Path $root 'cmdk.exe'
    $size = [math]::Round((Get-Item -LiteralPath $exe).Length / 1KB, 1)
    Write-Host "Built $exe ($size KB)"
} finally {
    Pop-Location
}
