# Compiles MacDock.exe with the C# compiler built into Windows (.NET Framework 4.x). No SDK needed.
# Usage: powershell -ExecutionPolicy Bypass -File .\build-dock.ps1 [-Install]
#   -Install : copy to %LOCALAPPDATA%\MacDock, add to Startup, start it.
param([switch]$Install)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$fw = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319'
$wpf = "$fw\WPF"
$out = Join-Path $here 'MacDock.exe'
& "$fw\csc.exe" /nologo /target:winexe /optimize+ /out:$out `
  /r:"$wpf\PresentationFramework.dll" /r:"$wpf\PresentationCore.dll" /r:"$wpf\WindowsBase.dll" /r:"$fw\System.Xaml.dll" /r:"$fw\System.Windows.Forms.dll" `
  "$here\MacDock.cs"
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
Write-Host "Built $out"

if ($Install) {
    $dst = Join-Path $env:LOCALAPPDATA 'MacDock'
    Get-Process MacDock -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep 1
    New-Item -ItemType Directory -Force $dst | Out-Null
    Copy-Item $out $dst -Force
    if (-not (Test-Path "$dst\dock.txt")) { Copy-Item "$here\dock.txt" $dst }
    $lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'MacDock.lnk'
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk); $s.TargetPath = "$dst\MacDock.exe"; $s.WorkingDirectory = $dst; $s.Save()
    Start-Process "$dst\MacDock.exe"
    Write-Host "Installed to $dst (edit dock.txt there, then restart MacDock)"
}
