param([ValidateSet('Install','PauseOnly')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../breath45/ai.dcx","$dir/../pauseonly/ani.dcx","$dir/../pauseonly/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/../pauseonly/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('79C40AC1829CFC374FBADC1AE2D94166661DBB07217EA00AD9F6E24E2EC7C235','5FA723325D18C6DACC26F47D708C2729375A2E56768A15C0C77D75EB0701E134','2941637A1154C1DFAC7A73ED3A9B468C13786A6C85E9536490E17E391CB90312')
$after=$before.Clone()
$after[0]='0384FE59C0E1F297151CE79E9EB116F14BAFE3F913330885831EEF8DB585F947'
$after[2]='DB4B6C645B973F2E9E15BD8E496EC11A41B9FEE04C6953173FD0BE8DD9F2BFFA'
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
  foreach($i in 0,2){Copy-Item -LiteralPath $to[$i] -Destination $live[$i] -Force}
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  foreach($i in 0,2){Copy-Item -LiteralPath $from[$i] -Destination $live[$i] -Force}
  throw
 }
}
if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
Write-Host "Emma $Mode verified"
