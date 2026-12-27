param([ValidateSet('Install','Hold','Retreat','Weights','Six','Reaction','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../retreat/ai.dcx","$dir/../hold/ani.dcx","$dir/../retreat/dinput8_Emma.dll")
$next=@("$dir/../retreat/ai.dcx","$dir/ani.dcx","$dir/../quick/dinput8_Emma.dll")
$before=@('7A676DDD87984F8A6093DACFAF117414C1958E87C28619F59AD7543D99A6E733','667746C0A42773EBB072554B0BF0F8BFBAF32335CF9254123AB80DB422DE5879','D5CF96771F00AA1B7E270029AC6DF2CB9F8ADB6350C9442CDF5C991794AE67EC')
$after=@($before[0],'047B357092AEE1101FD700FC681C0F2543F36BBB0000679FCD40D5A911BFF600','663D78900CB8511B3DDE013495EE6D1C6E1C709F2E90124A09AF1424D5679D50')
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
if($Mode -in 'Install','Hold'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../hold/deploy.ps1" -Mode $Mode}

