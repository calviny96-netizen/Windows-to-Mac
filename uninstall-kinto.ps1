# Stops Kinto and removes it from Startup. AutoHotkey/Flow/Windhawk stay installed
# (remove them from Settings > Apps if you want).
Get-Process AutoHotkey -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'kinto-start.vbs') -ErrorAction SilentlyContinue
Remove-Item (Join-Path $env:USERPROFILE '.kinto') -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'Kinto removed.'
