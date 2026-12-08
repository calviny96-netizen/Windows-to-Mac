# Windows-to-Mac installer (Windows 10/11)
# Installs: AutoHotkey v1 + Kinto (Mac-style shortcuts), Flow Launcher (Spotlight), Windhawk (UI mods).
# No winget/chocolatey needed. Run:  powershell -ExecutionPolicy Bypass -File .\install.ps1
# Options: -Layout win|mac  (win = standard PC keyboard, mac = Apple keyboard)
#          -SkipFlow -SkipWindhawk

param(
    [ValidateSet('win','mac')] [string]$Layout = 'win',
    [switch]$SkipFlow,
    [switch]$SkipWindhawk
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'

$dl = Join-Path $env:USERPROFILE 'Downloads\mac-setup'
New-Item -ItemType Directory -Force $dl | Out-Null

function Get-GitHubAsset($repo, $pattern, $tag) {
    $api = if ($tag) { "https://api.github.com/repos/$repo/releases/tags/$tag" } else { "https://api.github.com/repos/$repo/releases/latest" }
    $rel = Invoke-RestMethod $api -Headers @{ 'User-Agent' = 'windows-to-mac' }
    $asset = $rel.assets | Where-Object name -match $pattern | Select-Object -First 1
    if (-not $asset) { throw "No asset matching '$pattern' in $repo" }
    $out = Join-Path $dl $asset.name
    Write-Host "  download $repo $($rel.tag_name) -> $($asset.name)"
    Invoke-WebRequest $asset.browser_download_url -OutFile $out -UseBasicParsing
    return $out
}

# 1. AutoHotkey v1 (Kinto script is AHK v1 syntax)
$ahk = 'C:\Program Files\AutoHotkey\AutoHotkey.exe'
if (-not (Test-Path $ahk)) {
    Write-Host '[1/4] Installing AutoHotkey v1.1 (UAC prompt: click Yes)'
    $f = Get-GitHubAsset 'AutoHotkey/AutoHotkey' 'setup\.exe$' 'v1.1.37.02'
    Start-Process $f -ArgumentList '/S' -Verb RunAs -Wait
} else { Write-Host '[1/4] AutoHotkey already installed' }

# 2. Kinto config (replicates kinto setup.py without chocolatey/perl)
Write-Host "[2/4] Configuring Kinto (layout: $Layout)"
$zip = Join-Path $dl 'kinto.zip'
Invoke-WebRequest 'https://github.com/rbreaves/kinto/archive/refs/heads/master.zip' -OutFile $zip -UseBasicParsing
$src = Join-Path $dl 'kinto-master'
if (Test-Path $src) { Remove-Item $src -Recurse -Force }
Expand-Archive $zip -DestinationPath $dl -Force
$win = Join-Path $src 'windows'
$k = Join-Path $env:USERPROFILE '.kinto'
New-Item -ItemType Directory -Force $k | Out-Null

$t = [IO.File]::ReadAllText("$win\kinto.ahk")
$t = [regex]::Replace($t, '(?m)(; )(.*)(; Default)(?!( - ST2CODE))(.*)', '$2$3$5')
if ($Layout -eq 'mac') { $t = [regex]::Replace($t, '(?m)(; )(.*)(; MacModifiers)', '$2$3') }
else                   { $t = [regex]::Replace($t, '(?m)(; )(.*)(; WinModifiers)', '$2$3') }
[IO.File]::WriteAllText("$k\kinto.ahk", $t)
foreach ($f in 'usb.vbs','detectUSB.ahk','NoShell.vbs','toggle_kb.bat') { Copy-Item "$win\$f" $k -Force }
(Get-Content "$win\kinto-start.vbs" -Raw).Replace('{kbtype}', $Layout) | Set-Content "$k\kinto-start.vbs" -Encoding ASCII

$startup = [Environment]::GetFolderPath('Startup')
Copy-Item "$k\kinto-start.vbs" (Join-Path $startup 'kinto-start.vbs') -Force
Get-Process AutoHotkey -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Process wscript.exe -ArgumentList "`"$k\kinto-start.vbs`""

# 3. Flow Launcher (Alt+Space)
if (-not $SkipFlow) {
    if (-not (Test-Path "$env:LOCALAPPDATA\FlowLauncher")) {
        Write-Host '[3/4] Installing Flow Launcher'
        $f = Get-GitHubAsset 'Flow-Launcher/Flow.Launcher' 'Flow-Launcher-Setup\.exe$'
        Start-Process $f -ArgumentList '--silent' -Wait
    } else { Write-Host '[3/4] Flow Launcher already installed' }
}

# 4. Windhawk
if (-not $SkipWindhawk) {
    if (-not (Test-Path 'C:\Program Files\Windhawk\windhawk.exe')) {
        Write-Host '[4/4] Installing Windhawk (UAC prompt: click Yes)'
        $f = Get-GitHubAsset 'ramensoftware/windhawk' 'windhawk_setup\.exe$'
        Start-Process $f -ArgumentList '/S' -Verb RunAs -Wait
    } else { Write-Host '[4/4] Windhawk already installed' }
}

Write-Host ''
Write-Host 'Done. Kinto is running (Alt acts as Cmd). Flow Launcher: Alt+Space.'
Write-Host 'Optional: move taskbar to Top (Taskbar settings), install Nexus Dock manually from winstep.net.'
