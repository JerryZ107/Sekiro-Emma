param([ValidateSet('Install','Instant')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../instant/ai.dcx","$dir/../instant/ani.dcx","$dir/../instant/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/../instant/ani.dcx","$dir/../instant/dinput8_Emma.dll")
$before=@('CA1602F10EE04A5133D4A76645FBB5E91B1B087E64813D9AD65AC683573BDBE1','A1B73C814F025781B8289D67DD91F243F10639D6FA322181CEED2FC0E3307930','450F393693628699A3F5F009096C547475D875BBC3A770641F2AA1F4E7E7F3D9')
$after=$before.Clone()
$after[0]='79C40AC1829CFC374FBADC1AE2D94166661DBB07217EA00AD9F6E24E2EC7C235'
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
  Copy-Item -LiteralPath $to[0] -Destination $live[0] -Force
  if(!(Test-EmmaSet $live $want)){throw 'Verification failed'}
 }catch{
  Copy-Item -LiteralPath $from[0] -Destination $live[0] -Force
  throw
 }
}
if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
Write-Host "Emma $Mode verified"
