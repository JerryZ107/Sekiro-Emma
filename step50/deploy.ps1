param([ValidateSet('Install','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../breath/ai.dcx","$dir/../breath/ani.dcx","$dir/../breath/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/../breath/ani.dcx","$dir/../breath/dinput8_Emma.dll")
$before=@('56AAEE880856867564668D9DE04C276DB2F4B5FA2EF6BE2EFE0D21012EFD5BB0','B0BB62BDE0F7A563BF3FEBE5009A30D6D166F36E16E31AAE6180C53F0C0A056C','680617751363355552A92259608E392962D389F3F2863387A558EE159FDE0BEC')
$after=@('1871695505E6343F0735C489B868D002A1FB30F3622E3A3C4E9177AD9536976C','B0BB62BDE0F7A563BF3FEBE5009A30D6D166F36E16E31AAE6180C53F0C0A056C','680617751363355552A92259608E392962D389F3F2863387A558EE159FDE0BEC')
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
  foreach($i in 0){Copy-Item -LiteralPath $to[$i] -Destination $live[$i] -Force}
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  foreach($i in 0){Copy-Item -LiteralPath $from[$i] -Destination $live[$i] -Force}
  throw
 }
}
if($Mode -in 'Install','Breath'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../breath/deploy.ps1" -Mode $Mode}

