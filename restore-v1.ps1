$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$ai='../../mods/script/aicommon.luabnd.dcx'
$beh='../../mods/chr/c7400.behbnd.dcx'
if((Get-FileHash original.dcx).Hash -ne 'B8052279F570F5E03330C86E738D4E384ED1E60C3C00F428249391BFAE131025'){throw 'Backup changed'}
if((Get-FileHash $ai).Hash -ne (Get-FileHash aicommon.luabnd.dcx).Hash -or (Get-FileHash $beh).Hash -ne (Get-FileHash c7400.behbnd.dcx).Hash){throw 'Mods changed since deployment'}
Copy-Item -LiteralPath original.dcx -Destination $ai -Force
if((Get-FileHash $ai).Hash -ne (Get-FileHash original.dcx).Hash){throw 'Restore failed'}
Remove-Item -LiteralPath $beh
Write-Host 'Emma restored.'
