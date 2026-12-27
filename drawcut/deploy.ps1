param([ValidateSet('Install','Previous')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../dance23/ai.dcx","$dir/../throw258/ani.dcx","$dir/../confirm/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('F43FEFD4B7E58CCC936DF6C44BBA149DB04C42EA4B14D80A96EE3A68CFB0553D','289FC3AE691E0F6026E09F9D1A7B968283C1A316910876BB432BB0C644504DB8','DB4B6C645B973F2E9E15BD8E496EC11A41B9FEE04C6953173FD0BE8DD9F2BFFA')
$after=@('690CA4AD5229D308411B27875C0765E6719635FC17F853B0A7D893AB98BC169A','39CEC35D296F93135F1677F166147B6BC87397D7D248B2D44B40D8DE3D56B774','3CCE95603E31576864BBFAB7B4F3E70AC0725880F35DF9C9E941A07EDB67DC31')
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
if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
Write-Host "Emma $Mode verified"
