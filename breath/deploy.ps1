param([ValidateSet('Install','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../chain/ai.dcx","$dir/../chain/ani.dcx","$dir/../chain/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('E699EA8D65FD96E7B51BBF8B4D1B16A5E89E1920E525CB1A25CE24B0B73470EA','011FE6711B763B782E2A2521FFC3BA03B67BAA1185516BAFD7140FE608EAB485','F92D2AB366013D4D2ED9258F7132F13D1E02BCBA7E59ED52E1CFE5D0668E7B39')
$after=@('56AAEE880856867564668D9DE04C276DB2F4B5FA2EF6BE2EFE0D21012EFD5BB0','B0BB62BDE0F7A563BF3FEBE5009A30D6D166F36E16E31AAE6180C53F0C0A056C','680617751363355552A92259608E392962D389F3F2863387A558EE159FDE0BEC')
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
if($Mode -in 'Install','Chain'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../chain/deploy.ps1" -Mode $Mode}

