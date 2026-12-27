param([ValidateSet('Install','OriginalPause')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../retreat/ai.dcx","$dir/../originalpause/ani.dcx","$dir/../retreat/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('7A676DDD87984F8A6093DACFAF117414C1958E87C28619F59AD7543D99A6E733','C388DD8076DE6B8F4AD7F421AADF8004966ABF7BE3808F2A79958F2BBE43B86E','D5CF96771F00AA1B7E270029AC6DF2CB9F8ADB6350C9442CDF5C991794AE67EC')
$after=@('CA1602F10EE04A5133D4A76645FBB5E91B1B087E64813D9AD65AC683573BDBE1','A1B73C814F025781B8289D67DD91F243F10639D6FA322181CEED2FC0E3307930','450F393693628699A3F5F009096C547475D875BBC3A770641F2AA1F4E7E7F3D9')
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
