#requires -Version 5.1
<#
.SYNOPSIS
  Creates (or updates) a GitHub release and uploads the Windows zip.

.DESCRIPTION
  Needs a GitHub token with repo contents. Set GITHUB_TOKEN, or have git's
  credential helper store a token for github.com. The release is created for
  the tag v<Version>; the repository defaults to ruletz/cmdk.

.PARAMETER Version
  Version without the leading v. Default: read from package.blood.

.PARAMETER Repo
  owner/name. Default: ruletz/cmdk.

.PARAMETER SkipPackage
  Upload the zip that already exists in dist\.
#>
[CmdletBinding()]
param(
    [string]$Version = '',
    [string]$Repo = 'ruletz/cmdk',
    [switch]$SkipPackage
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($Version)) {
    $pkg = Get-Content -LiteralPath (Join-Path $root 'package.blood') -Raw
    if ($pkg -match 'version:\s*"([^"]+)"') { $Version = $Matches[1] } else { throw 'Pass -Version.' }
}
$tag = 'v' + $Version

if (-not $SkipPackage) {
    & (Join-Path $PSScriptRoot 'package.ps1') -Version $Version
    if ($LASTEXITCODE -ne 0) { throw 'package failed' }
}

$zipName = "cmdkids-$Version-windows-x86_64.zip"
$zip = Join-Path $root ("dist\" + $zipName)
$sums = Join-Path $root 'dist\SHA256SUMS.txt'
if (-not (Test-Path -LiteralPath $zip)) { throw "Missing $zip" }

function Get-GitHubToken {
    if ($env:GITHUB_TOKEN) { return $env:GITHUB_TOKEN.Trim() }
    $env:GIT_TERMINAL_PROMPT = '0'
    $out = "protocol=https`nhost=github.com`n`n" | git credential fill 2>$null
    $line = @($out -split "`n" | Where-Object { $_ -match '^password=' }) | Select-Object -First 1
    if (-not $line) { throw 'No GitHub token found. Set GITHUB_TOKEN or sign in with git credential manager.' }
    return $line.Substring(9).Trim()
}

$token = Get-GitHubToken
$headers = @{
    Authorization          = 'Bearer ' + $token
    Accept                 = 'application/vnd.github+json'
    'User-Agent'           = 'cmdkids-release-script'
    'X-GitHub-Api-Version' = '2022-11-28'
}
$api = 'https://api.github.com/repos/' + $Repo

# Create the release, or reuse an existing draft/release for this tag.
$release = $null
try {
    $release = Invoke-RestMethod -Method Get -Headers $headers -Uri ($api + '/releases/tags/' + $tag)
} catch {
    $body = @{
        tag_name         = $tag
        target_commitish = 'main'
        name             = "Command Prompt (Kids) $Version"
        body             = (Get-Content -LiteralPath (Join-Path $root 'RELEASE_NOTES.md') -Raw)
        draft            = $false
        prerelease       = $false
    } | ConvertTo-Json -Depth 4
    $release = Invoke-RestMethod -Method Post -Headers $headers -Uri ($api + '/releases') -ContentType 'application/json' -Body $body
}

$msi = Join-Path $root ("dist\cmdkids-$Version-x64.msi")
foreach ($asset in @($zip, $msi, $sums)) {
    $assetName = Split-Path -Leaf $asset
    $uploadUrl = ($release.upload_url -replace '\{\?name,label\}', '') + '?name=' + [uri]::EscapeDataString($assetName)
    Write-Host "Uploading $assetName"
    Invoke-RestMethod -Method Post -Headers $headers -Uri $uploadUrl -ContentType 'application/octet-stream' -InFile $asset | Out-Null
}
Write-Host "Release $tag published: $($release.html_url)"
