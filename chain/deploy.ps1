param([ValidateSet('Install','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../pursuit/ai.dcx","$dir/../v5/ani.dcx","$dir/../pursuit/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('2E0B7F44425B4101E258A10EB3F5B6774325D83B38EF8887C1EF032DFDB35786','08AE118075942B314D24D0CCC787BA388CEE6DC3824FC9BE3B1FEFF5E2A4215A','A62DC88643A0493EAB3CA6270D9E17FD37F1E5E31A2126350A112C329D094AB4')
$after=@('E699EA8D65FD96E7B51BBF8B4D1B16A5E89E1920E525CB1A25CE24B0B73470EA','011FE6711B763B782E2A2521FFC3BA03B67BAA1185516BAFD7140FE608EAB485','F92D2AB366013D4D2ED9258F7132F13D1E02BCBA7E59ED52E1CFE5D0668E7B39')
function Test-EmmaSet($paths,$hashes){
 foreach($i in 0..2){
  if(!(Test-Path -LiteralPath $paths[$i]) -or (Get-FileHash -LiteralPath $paths[$i]).Hash -ne $hashes[$i]){return $false}
 }
 return $true
}
if(!(Test-EmmaSet $prior $before) -or !(Test-EmmaSet $next $after)){throw 'Backup or build mismatch'}
if($Mode -eq 'Install'){$from=$prior;$to=$next;$expected=$before;$want=$after}
else{$from=$next;$to=$prior;$expected=$after;$want=$before}
if(Test-EmmaSet $live $expected){
 try{
  foreach($i in 0..2){Copy-Item -LiteralPath $to[$i] -Destination $live[$i] -Force}
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  foreach($i in 0..2){Copy-Item -LiteralPath $from[$i] -Destination $live[$i] -Force}
  throw
 }
}
if($Mode -in 'Install','Pursuit'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../pursuit/deploy.ps1" -Mode $Mode}

