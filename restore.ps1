$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$ai='../../mods/script/aicommon.luabnd.dcx'
$beh='../../mods/chr/c7400.behbnd.dcx'
if((Get-FileHash original.dcx).Hash -ne 'B8052279F570F5E03330C86E738D4E384ED1E60C3C00F428249391BFAE131025'){throw 'Backup changed'}
if((Get-FileHash $ai).Hash -ne '43BD615028CC1E911C623A7F3FA1AE175EA7C894C735B121BA8A88E611850D76'){throw 'Mods changed since deployment'}
& "$PSScriptRoot/remove-frames.ps1"
Copy-Item -LiteralPath original.dcx -Destination $ai -Force
if((Get-FileHash $ai).Hash -ne (Get-FileHash original.dcx).Hash){throw 'Restore failed'}
Write-Host 'Emma restored.'

