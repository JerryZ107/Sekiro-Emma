param([ValidateSet('Install','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$ai="$game/mods/script/aicommon.luabnd.dcx"
$dll="$game/dinput8_Emma.dll"
$ani="$game/mods/chr/c7400.anibnd.dcx"
$old="$dir/../trace"
function Confirm-TraceHash($p,$expected){
 if((Get-FileHash -LiteralPath $p).Hash -ne $expected){throw "Conflict at $p"}
}
$oldDll='CB50C9DDC5DA0D68A0F6CEE74560781120388AA1B95F6FB143E3F19C87F15D25'
$oldAi='B72A99B1407BFF99475FD5991EBFB72480550DBD12839D2C054FF018D98D3320'
$newDll='A62DC88643A0493EAB3CA6270D9E17FD37F1E5E31A2126350A112C329D094AB4'
$newAi='2E0B7F44425B4101E258A10EB3F5B6774325D83B38EF8887C1EF032DFDB35786'
Confirm-TraceHash "$old/ai.dcx" $oldAi
Confirm-TraceHash "$old/dinput8_Emma.dll" $oldDll
Confirm-TraceHash "$dir/ai.dcx" $newAi
Confirm-TraceHash "$dir/dinput8_Emma.dll" $newDll
if($Mode -eq 'Install' -or ((Test-Path $dll) -and (Get-FileHash $dll).Hash -eq $newDll)){
 Confirm-TraceHash $ani '08AE118075942B314D24D0CCC787BA388CEE6DC3824FC9BE3B1FEFF5E2A4215A'
 if($Mode -eq 'Install'){$from=$old;$to=$dir;$before=$oldDll,$oldAi;$after=$newDll,$newAi}
 else{$from=$dir;$to=$old;$before=$newDll,$newAi;$after=$oldDll,$oldAi}
 Confirm-TraceHash $dll $before[0]
 Confirm-TraceHash $ai $before[1]
 try{
  Copy-Item -LiteralPath "$to/dinput8_Emma.dll" -Destination $dll -Force
  Copy-Item -LiteralPath "$to/ai.dcx" -Destination $ai -Force
  Confirm-TraceHash $dll $after[0]
  Confirm-TraceHash $ai $after[1]
 }catch{
  Copy-Item -LiteralPath "$from/dinput8_Emma.dll" -Destination $dll -Force
  Copy-Item -LiteralPath "$from/ai.dcx" -Destination $ai -Force
  throw
 }
 Write-Host "Pursuit $Mode verified"
}
if($Mode -in 'Undo','V4','V2','Original'){& "$old/deploy.ps1" -Mode $Mode}
