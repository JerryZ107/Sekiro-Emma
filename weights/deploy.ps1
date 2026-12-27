param([ValidateSet('Install','Six','Reaction','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../six/ai.dcx","$dir/../six/ani.dcx","$dir/../six/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/../six/ani.dcx","$dir/../six/dinput8_Emma.dll")
$before=@('56E54185BA6B7036164617F79ABD87C8363F104B4D7B7C9A785AD148838DAB58','8EE7EBFF956AB0984F7EC13E58B4CE41F32B6813836858E73DF1DD468BE38978','B2DE64CF719BAE7D47C564F9DAB6AA20AF349057881E849D00ACDEF9AAEBA6FB')
$after=$before.Clone()
$after[0]='2612DAE7D126A029E7686E2BBEE6393BD001447188279429E286DC01A3CA2A66'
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
if($Mode -in 'Install','Six'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../six/deploy.ps1" -Mode $Mode}


