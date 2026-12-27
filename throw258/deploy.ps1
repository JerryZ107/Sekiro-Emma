param([ValidateSet('Install','Confirm')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../confirm/ai.dcx","$dir/../pauseonly/ani.dcx","$dir/../confirm/dinput8_Emma.dll")
$next=@("$dir/../confirm/ai.dcx","$dir/ani.dcx","$dir/../confirm/dinput8_Emma.dll")
$before=@('0384FE59C0E1F297151CE79E9EB116F14BAFE3F913330885831EEF8DB585F947','5FA723325D18C6DACC26F47D708C2729375A2E56768A15C0C77D75EB0701E134','DB4B6C645B973F2E9E15BD8E496EC11A41B9FEE04C6953173FD0BE8DD9F2BFFA')
$after=$before.Clone()
$after[1]='289FC3AE691E0F6026E09F9D1A7B968283C1A316910876BB432BB0C644504DB8'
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
  Copy-Item -LiteralPath $to[1] -Destination $live[1] -Force
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  Copy-Item -LiteralPath $from[1] -Destination $live[1] -Force
  throw
 }
}
if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
Write-Host "Emma $Mode verified"
