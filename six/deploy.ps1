param([ValidateSet('Install','Reaction','Step50','Breath','Chain','Pursuit','Previous','Undo','V4','V2','Original')][string]$Mode='Install')
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$dir=$PSScriptRoot
$game=(Resolve-Path "$dir/../../..").Path
$live=@("$game/mods/script/aicommon.luabnd.dcx","$game/mods/chr/c7400.anibnd.dcx","$game/dinput8_Emma.dll")
$prior=@("$dir/../reaction/ai.dcx","$dir/../reaction/ani.dcx","$dir/../reaction/dinput8_Emma.dll")
$next=@("$dir/ai.dcx","$dir/ani.dcx","$dir/dinput8_Emma.dll")
$before=@('270B35ABEAEB5EEBE6C4A65A487250767754F2CDC340C7A797C581433E54CCEE','5E348AA41CC1511B4249441B32D052934B80C08C76D9A5148FBEC3E6E51E9769','0681EEDE890BD42AD3B0DC0E59612D38513BE6690969BBB2D9B37F04A931C5BA')
$after=@('56E54185BA6B7036164617F79ABD87C8363F104B4D7B7C9A785AD148838DAB58','8EE7EBFF956AB0984F7EC13E58B4CE41F32B6813836858E73DF1DD468BE38978','B2DE64CF719BAE7D47C564F9DAB6AA20AF349057881E849D00ACDEF9AAEBA6FB')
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
if($Mode -in 'Install','Reaction'){
 if(!(Test-EmmaSet $live $want)){throw 'Conflicting live files'}
 Write-Host "Emma $Mode verified"
}else{& "$dir/../reaction/deploy.ps1" -Mode $Mode}

