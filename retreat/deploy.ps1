param([ValidateSet('Install','Weights','Six','Reaction','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../weights/ai.dcx","$dir/../six/ani.dcx","$dir/../six/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('2612DAE7D126A029E7686E2BBEE6393BD001447188279429E286DC01A3CA2A66','8EE7EBFF956AB0984F7EC13E58B4CE41F32B6813836858E73DF1DD468BE38978','B2DE64CF719BAE7D47C564F9DAB6AA20AF349057881E849D00ACDEF9AAEBA6FB')
$after=@('7A676DDD87984F8A6093DACFAF117414C1958E87C28619F59AD7543D99A6E733','3A1BCF30FF2B62E4581B576E32D47C693525A59846E5DBE26FF58896FBEF5483','D5CF96771F00AA1B7E270029AC6DF2CB9F8ADB6350C9442CDF5C991794AE67EC')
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
if($Mode -in 'Install','Weights'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../weights/deploy.ps1" -Mode $Mode}

