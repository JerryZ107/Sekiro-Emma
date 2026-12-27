param([ValidateSet('Install','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../step50/ai.dcx","$dir/../breath/ani.dcx","$dir/../breath/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('1871695505E6343F0735C489B868D002A1FB30F3622E3A3C4E9177AD9536976C','B0BB62BDE0F7A563BF3FEBE5009A30D6D166F36E16E31AAE6180C53F0C0A056C','680617751363355552A92259608E392962D389F3F2863387A558EE159FDE0BEC')
$after=@('270B35ABEAEB5EEBE6C4A65A487250767754F2CDC340C7A797C581433E54CCEE','5E348AA41CC1511B4249441B32D052934B80C08C76D9A5148FBEC3E6E51E9769','0681EEDE890BD42AD3B0DC0E59612D38513BE6690969BBB2D9B37F04A931C5BA')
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
if($Mode -in 'Install','Step50'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../step50/deploy.ps1" -Mode $Mode}

