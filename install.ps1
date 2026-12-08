# Windows-to-Mac installer (Windows 10/11)
# Installs: AutoHotkey v1 + Kinto (Mac-style shortcuts), Flow Launcher (Spotlight), Windhawk (UI mods).
# No winget/chocolatey needed. Run:  powershell -ExecutionPolicy Bypass -File .\install.ps1
# Options: -Layout win|mac  (win = standard PC keyboard, mac = Apple keyboard)
#          -SkipFlow -SkipWindhawk

param(
    [ValidateSet('win','mac')] [string]$Layout = 'win',
    [switch]$SkipFlow,
    [switch]$SkipWindhawk,
    [switch]$SkipTabs,
    [switch]$SkipDock,
    [switch]$SkipWallpaper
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
# Cmd+Space opens Flow Launcher (Spotlight) instead of the Start menu
$t = $t.Replace('$^Space::Send ^{Esc}', '$^Space::Send !{Space}   ; Cmd+Space -> Flow Launcher')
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

# 5. QTTabBar (tabs in File Explorer)
if (-not $SkipTabs) {
    Write-Host '[5/7] Installing QTTabBar (UAC prompt: click Yes)'
    $f = Get-GitHubAsset 'indiff/qttabbar' 'Setup.*\.exe$'
    Start-Process $f -ArgumentList '/quiet','/norestart' -Verb RunAs -Wait
    # Open new folders as tabs + Mac-like font
    $qt = 'HKCU:\Software\QTTabBar\Config'
    New-Item "$qt\Window" -Force | Out-Null; New-Item "$qt\Skin" -Force | Out-Null
    Set-ItemProperty "$qt\Window" CaptureNewWindows 1
    Set-ItemProperty "$qt\Window" AutoHookWindow 1
    Set-ItemProperty "$qt\Skin" TabTextFont '{"<FontName>k__BackingField":"Segoe UI","<FontSize>k__BackingField":9,"<FontStyle>k__BackingField":0}'
    # Turn the QTTabBar toolbar on in Explorer, then close the window so Explorer saves the layout
    Start-Process explorer.exe $env:USERPROFILE; Start-Sleep 5
    $shell = New-Object -ComObject Shell.Application
    foreach ($w in @($shell.Windows())) {
        if ($w.FullName -match 'explorer\.exe') {
            try { $w.ShowBrowserBar('{D2BF470E-ED1C-487F-A333-2BD8835EB6CE}', $true); Start-Sleep 2; $w.Quit() } catch { }
        }
    }
}

# 6. MacDock (own lightweight dock) + reserve space so maximized windows stop above it
if (-not $SkipDock) {
    Write-Host '[6/7] Building MacDock'
    & (Join-Path $PSScriptRoot 'dock\build-dock.ps1') -Install
    # auto-hide the Windows taskbar so the dock is the main bar
    $p = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StuckRects3'
    $v = (Get-ItemProperty $p).Settings; $v[8] = $v[8] -bor 1; Set-ItemProperty $p Settings $v
}

# 7. Golden Gate wallpaper (Rich Niewiroski Jr., CC BY 2.5, Wikimedia Commons)
if (-not $SkipWallpaper) {
    Write-Host '[7/7] Setting Golden Gate wallpaper'
    $api = 'https://commons.wikimedia.org/w/api.php?action=query&titles=File:GoldenGateBridge-001.jpg&prop=imageinfo&iiprop=url&iiurlwidth=3840&format=json'
    $r = Invoke-RestMethod $api -Headers @{ 'User-Agent' = 'windows-to-mac/1.0' }
    $url = ($r.query.pages.PSObject.Properties.Value).imageinfo[0].thumburl
    $wp = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'golden-gate.jpg'
    Invoke-WebRequest $url -OutFile $wp -UseBasicParsing -Headers @{ 'User-Agent' = 'windows-to-mac/1.0' }
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' WallpaperStyle 10
    Set-ItemProperty 'HKCU:\Control Panel\Desktop' TileWallpaper 0
    Add-Type 'using System.Runtime.InteropServices; public class WinWall { [DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int SystemParametersInfo(int a, int b, string c, int d); }'
    [WinWall]::SystemParametersInfo(20, 0, $wp, 3) | Out-Null
}

# Restart Explorer so QTTabBar loads and taskbar auto-hide applies
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep 5
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer }

Write-Host ''
Write-Host 'Done. Alt acts as Cmd, Alt+Space = Spotlight (Flow Launcher), MacDock at the bottom.'
Write-Host 'Explorer tabs: if no tab bar shows, open File Explorer > View > Options (arrow) > tick "QTTabBar".'
