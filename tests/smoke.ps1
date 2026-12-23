#requires -Version 5.1
<#
.SYNOPSIS
  End-to-end smoke tests for cmdk.exe. Needs Node.js for the mock AI endpoint.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'cmdk.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    throw "cmdk.exe not found. Run scripts\build.ps1 first."
}
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    throw 'Node.js is required for the mock endpoint. Install Node or skip tests\smoke.ps1.'
}

$port = 8765
$base = "http://127.0.0.1:$port/v1"
$work = Join-Path $env:TEMP ('cmdkids-smoke-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work -Force | Out-Null
$config = Join-Path $work 'config.json'
$mockConfig = Join-Path $work 'mock-config.json'
$failed = 0
$passed = 0
$server = $null

function Check([string]$name, [bool]$ok, [string]$detail = '') {
    if ($ok) {
        $script:passed++
        Write-Host ("PASS  " + $name)
    } else {
        $script:failed++
        Write-Host ("FAIL  " + $name)
        if ($detail) { Write-Host ("      " + ($detail -replace "`r?`n", ' | ')) }
    }
}

function Run-Cmdk {
    param([string[]]$Arguments, [string[]]$InputLines = @(), [hashtable]$Environment = @{})
    $old = @{}
    foreach ($k in $Environment.Keys) {
        $old[$k] = [Environment]::GetEnvironmentVariable($k, 'Process')
        [Environment]::SetEnvironmentVariable($k, $Environment[$k], 'Process')
    }
    try {
        if ($InputLines.Count -gt 0) {
            $output = @($InputLines | & $exe @Arguments 2>&1 | ForEach-Object { $_.ToString() }) -join "`n"
        } else {
            $output = @(& $exe @Arguments 2>&1 | ForEach-Object { $_.ToString() }) -join "`n"
        }
        return @{ Output = $output; Code = $LASTEXITCODE }
    } finally {
        foreach ($k in $Environment.Keys) {
            if ($null -eq $old[$k]) { Remove-Item ("Env:" + $k) -ErrorAction SilentlyContinue }
            else { [Environment]::SetEnvironmentVariable($k, $old[$k], 'Process') }
        }
    }
}

try {
    $server = Start-Process -FilePath node -ArgumentList @((Join-Path $PSScriptRoot 'mock-openai.js'), "$port") -PassThru -WindowStyle Hidden
    $ready = $false
    for ($i = 0; $i -lt 40; $i++) {
        try {
            $null = Invoke-RestMethod -Uri ($base + '/models') -TimeoutSec 1
            $ready = $true
            break
        } catch {
            Start-Sleep -Milliseconds 150
        }
    }
    if (-not $ready) { throw "Mock endpoint did not start on port $port" }

    $r = Run-Cmdk @('--version')
    Check 'version reports Command Prompt (Kids)' (($r.Output -match 'Command Prompt \(Kids\)') -and $r.Code -eq 0) $r.Output

    $r = Run-Cmdk @('--config', $config, '--provider', 'none', '/c', 'echo raw-ok')
    Check 'literal cmd command runs fast path' (($r.Output -match 'raw-ok') -and $r.Code -eq 0) $r.Output

    Push-Location $root
    try {
        $r = Run-Cmdk @('--config', $config, '--provider', 'none', '/c', 'list files')
        Check 'instant intent list files -> dir' (($r.Output -match 'package\.blood') -and $r.Code -eq 0) $r.Output
    } finally { Pop-Location }

    $r = Run-Cmdk @('--config', $config, '--provider', 'none') @("cd /d $work", 'cd', 'exit')
    Check 'cd persists between piped turns' ($r.Output -match [regex]::Escape($work)) $r.Output

    $r = Run-Cmdk @('--config', $config, '--provider', 'none', '/c', 'format c:')
    Check 'format c: asks for y/n confirmation, never a hard refusal' (($r.Output -match 'this formats a drive') -and ($r.Output -match 'Run it\? y/n') -and ($r.Output -match 'Cancelled')) ("code=$($r.Code) " + $r.Output)

    $mockArgs = @('--config', $mockConfig, '--provider', 'custom', '--api-base', $base, '--model', 'mock/tiny-chat', '--api-key', 'test')
    $r = Run-Cmdk ($mockArgs + @('/c', 'make me a sandwich'))
    Check 'AI middleman translates and runs via custom endpoint' (($r.Output -match 'mock-ok') -and $r.Code -eq 0) $r.Output

    $r = Run-Cmdk $mockArgs @("cd /d $work", 'make me a sandwich', 'exit')
    Check 'custom endpoint works in piped session' ($r.Output -match 'mock-ok') $r.Output

    Set-Content -LiteralPath (Join-Path $work 'mock.tmp') -Value 'junk'
    $r = Run-Cmdk $mockArgs @("cd /d $work", 'delete the test file', 'y', 'exit')
    Check 'AI asks y/n, y executes proposed command' (-not (Test-Path -LiteralPath (Join-Path $work 'mock.tmp'))) $r.Output

    Set-Content -LiteralPath (Join-Path $work 'mock.tmp') -Value 'junk'
    $r = Run-Cmdk $mockArgs @("cd /d $work", 'delete the test file', 'n', 'exit')
    Check 'AI asks y/n, n cancels and keeps the file' (Test-Path -LiteralPath (Join-Path $work 'mock.tmp')) $r.Output

    $autoConfig = Join-Path $work 'auto.json'
    $r = Run-Cmdk @('--config', $autoConfig, '--provider', 'pollinations') @('settings', '4', $base, '', 'y', 'b', 'exit') @{ CMDKIDS_FORCE_INTERACTIVE = '1' }
    $saved = $false
    if (Test-Path -LiteralPath $autoConfig) {
        $raw = Get-Content -LiteralPath $autoConfig -Raw
        $saved = ($raw -match '"model": "mock/tiny-chat"') -and ($raw -match '"provider": "custom"')
    }
    Check 'auto-detect searches /models and saves translated config' $saved $r.Output

    $r = Run-Cmdk @('--config', $config, '--provider', 'none') @("cd /d $work", 'go to parent folder', 'cd', 'exit')
    Check 'instant go to parent folder' ($r.Output -match [regex]::Escape((Split-Path -Parent $work))) $r.Output
}
finally {
    if ($server -and -not $server.HasExited) { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "Smoke tests: $passed passed, $failed failed"
if ($failed -gt 0) { exit 1 }
