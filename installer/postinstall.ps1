# Runs at the end of the MSI install as SYSTEM/admin: sets "Run as administrator" on the shortcuts.
$ErrorActionPreference = 'SilentlyContinue'

function Set-RunAsAdmin([string]$shortcutPath) {
    if (-not (Test-Path -LiteralPath $shortcutPath)) { return }
    $bytes = [System.IO.File]::ReadAllBytes($shortcutPath)
    if ($bytes.Length -gt 0x16) {
        $bytes[0x15] = [byte]($bytes[0x15] -bor 0x20)
        [System.IO.File]::WriteAllBytes($shortcutPath, $bytes)
    }
}

$menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Command Prompt (Kids)'
foreach ($name in @('cmd', 'cmdk', 'console', 'terminal', 'Command Prompt (Kids)')) {
    Set-RunAsAdmin (Join-Path $menu ($name + '.lnk'))
}
$desktop = [Environment]::GetFolderPath('CommonDesktopDirectory')
if ($desktop) { Set-RunAsAdmin (Join-Path $desktop 'Command Prompt (Kids).lnk') }
