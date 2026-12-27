param([ValidateSet('V5','V4','V2','Original')] [string]$Mode)
$ErrorActionPreference='Stop'
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$root=(Resolve-Path "$PSScriptRoot/../../..").Path
$ai="$root/mods/script/aicommon.luabnd.dcx"
$ani="$root/mods/chr/c7400.anibnd.dcx"
$dll="$root/dinput8_Emma.dll"
$files=@{
 'ai.dcx'='A234B1489865556DB11099D97FB07FED21951C91D621711AB7B7109C30992742'
 'ani.dcx'='08AE118075942B314D24D0CCC787BA388CEE6DC3824FC9BE3B1FEFF5E2A4215A'
 'dinput8_Emma.dll'='0204C44A03F016E1D340A9E60F95D2EFD7A1920626DC865E1CAFB0B59BB2299C'
 'v2.dcx'='43BD615028CC1E911C623A7F3FA1AE175EA7C894C735B121BA8A88E611850D76'
 'v4.dcx'='C0FDEA94F73C62BAA0DC2669EC6610CF5FDD497AB1918727CDBEB6289813D6A8'
 '../original.dcx'='B8052279F570F5E03330C86E738D4E384ED1E60C3C00F428249391BFAE131025'
}
function Confirm-EmmaFile($path,$expected){
 if((Get-FileHash -LiteralPath $path).Hash -ne $files[$expected]){throw "Conflict at $path"}
}
function Install-EmmaFile($file,$target){
 Copy-Item -LiteralPath "$PSScriptRoot/$file" -Destination $target -Force
 Confirm-EmmaFile $target $file
}
if($Mode -eq 'V5'){
 foreach($k in $files.Keys){Confirm-EmmaFile "$PSScriptRoot/$k" $k}
 Confirm-EmmaFile $ai 'v2.dcx'
 Confirm-EmmaFile $ani 'v4.dcx'
 if((Test-Path $dll) -or (Test-Path "$root/mods/chr/c7400.behbnd.dcx")){throw 'Other Emma mod'}
 try{
  Install-EmmaFile 'ai.dcx' $ai
  Install-EmmaFile 'ani.dcx' $ani
  [IO.File]::Copy("$PSScriptRoot/dinput8_Emma.dll",$dll,$false)
  Confirm-EmmaFile $dll 'dinput8_Emma.dll'
 }catch{
  Install-EmmaFile 'v2.dcx' $ai
  Install-EmmaFile 'v4.dcx' $ani
  throw
 }
}else{
 Confirm-EmmaFile "$PSScriptRoot/v2.dcx" 'v2.dcx'
 Confirm-EmmaFile "$PSScriptRoot/v4.dcx" 'v4.dcx'
 Confirm-EmmaFile "$PSScriptRoot/../original.dcx" '../original.dcx'
 if(Test-Path $dll){Confirm-EmmaFile $dll 'dinput8_Emma.dll'}
 if((Get-FileHash $ai).Hash -notin @($files['v2.dcx'],$files['ai.dcx'])){throw 'AI changed'}
 if((Test-Path $ani) -and (Get-FileHash $ani).Hash -notin @($files['ani.dcx'],$files['v4.dcx'])){throw 'Animation changed'}
 if(Test-Path $dll){Remove-Item -LiteralPath $dll}
 if($Mode -eq 'V4'){Install-EmmaFile 'v4.dcx' $ani}
 elseif(Test-Path $ani){Remove-Item -LiteralPath $ani}
 if($Mode -eq 'Original'){Install-EmmaFile '../original.dcx' $ai}
 else{Install-EmmaFile 'v2.dcx' $ai}
}
Write-Host "Emma $Mode verified"
