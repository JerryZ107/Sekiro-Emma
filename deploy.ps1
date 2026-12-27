$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:PATH="$pwd;$env:PATH"
$lib='D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib'; Add-Type -Path "$lib/SoulsFormats.dll"; $path=(Resolve-Path ../../mods/script/aicommon.luabnd.dcx).Path; $b=[SoulsFormats.BND4]::Read($path); 
$ai=$path
$base=(Resolve-Path ../../chr/c7400.behbnd.dcx).Path
$dest="$pwd/../../mods/chr/c7400.behbnd.dcx"
if((Get-FileHash $ai).Hash -ne 'B8052279F570F5E03330C86E738D4E384ED1E60C3C00F428249391BFAE131025' -or (Get-FileHash $base).Hash -ne 'A31099A78A5B49F66D5A8E6933C816FEC7716FA6CB05835826F3CECD9209486B' -or (Test-Path $dest)){throw 'unexpected base'}
function Build-EmmaPackage($source,$pattern,$file,$out){
 $pkg=[SoulsFormats.BND4]::Read($source)
 $entry=@($pkg.Files | Where-Object Name -match $pattern)
 if ($entry.Count -ne 1){throw 'entry'}
 $entry[0].Bytes=[IO.File]::ReadAllBytes("$pwd/$file")
 $pkg.Write("$pwd/$out")
 if($out -eq "c7400.behbnd.dcx"){python krak.py; if($LASTEXITCODE){throw "compress"}}
 $check=[SoulsFormats.BND4]::Read("$pwd/$out")
 if($check.Files.Count -ne $pkg.Files.Count -or $pkg.Compression -ne $check.Compression){throw 'structure'}
 for($i=0;$i -lt $check.Files.Count;$i++){
  $x=$pkg.Files[$i];$y=$check.Files[$i]
  if($x.Name -ne $y.Name -or $x.ID -ne $y.ID -or ![Linq.Enumerable]::SequenceEqual[byte]($x.Bytes,$y.Bytes)){throw "diff $i"}
 }
 "$out verified $($check.Files.Count) $($check.Compression)"
}
Build-EmmaPackage $ai '740000_battle.lua$' patched.lua aicommon.luabnd.dcx
Build-EmmaPackage $base 'Behaviors.*c9997.hkx$' test.hkx c7400.behbnd.dcx
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'game running'}
if(!(Test-Path original.dcx)){Copy-Item $ai original.dcx}
if((Get-FileHash original.dcx).Hash -ne (Get-FileHash $ai).Hash){throw 'backup'}
Copy-Item c7400.behbnd.dcx $dest
Copy-Item aicommon.luabnd.dcx $ai -Force
foreach($f in $ai,$dest){if((Get-FileHash $f).Hash -ne (Get-FileHash (Split-Path $f -Leaf)).Hash){throw 'deploy'}; "verified $f"}

