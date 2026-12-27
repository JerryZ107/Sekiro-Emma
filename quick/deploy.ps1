param([ValidateSet('Install','Retreat','Weights','Six','Reaction','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../retreat/ai.dcx","$dir/../retreat/ani.dcx","$dir/../retreat/dinput8_Emma.dll")
$next=@("$dir/../retreat/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('7A676DDD87984F8A6093DACFAF117414C1958E87C28619F59AD7543D99A6E733','3A1BCF30FF2B62E4581B576E32D47C693525A59846E5DBE26FF58896FBEF5483','D5CF96771F00AA1B7E270029AC6DF2CB9F8ADB6350C9442CDF5C991794AE67EC')
$after=@($before[0],'2E6CFF4434831D215B2F0716BB6DF7B30432ADD6F0C1ED043FFAA2C457983AFC','663D78900CB8511B3DDE013495EE6D1C6E1C709F2E90124A09AF1424D5679D50')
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
if($Mode -in 'Install','Retreat'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../retreat/deploy.ps1" -Mode $Mode}

