param([ValidateSet('Install','Breath45')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../breath45/ai.dcx","$dir/../instant/ani.dcx","$dir/../instant/dinput8_Emma.dll")
$next=@("$dir/../breath45/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('79C40AC1829CFC374FBADC1AE2D94166661DBB07217EA00AD9F6E24E2EC7C235','A1B73C814F025781B8289D67DD91F243F10639D6FA322181CEED2FC0E3307930','450F393693628699A3F5F009096C547475D875BBC3A770641F2AA1F4E7E7F3D9')
$after=@('79C40AC1829CFC374FBADC1AE2D94166661DBB07217EA00AD9F6E24E2EC7C235','5FA723325D18C6DACC26F47D708C2729375A2E56768A15C0C77D75EB0701E134','2941637A1154C1DFAC7A73ED3A9B468C13786A6C85E9536490E17E391CB90312')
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
  foreach($i in 1..2){Copy-Item -LiteralPath $to[$i] -Destination $live[$i] -Force}
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  foreach($i in 1..2){Copy-Item -LiteralPath $from[$i] -Destination $live[$i] -Force}
  throw
 }
}
if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
Write-Host "Emma $Mode verified"
