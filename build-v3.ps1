$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:PATH="$pwd;$env:PATH"
$lib='D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib'; Add-Type -Path "$lib/SoulsFormats.dll"; $path=(Resolve-Path ../../mods/script/aicommon.luabnd.dcx).Path; $b=[SoulsFormats.BND4]::Read($path); 
$ai=$path
function Build-EmmaPackage($source,$pattern,$file,$out){
 $pkg=[SoulsFormats.BND4]::Read($source)
 $entry=@($pkg.Files | Where-Object Name -match $pattern)
 if ($entry.Count -ne 1){throw 'entry'}
 $entry[0].Bytes=[IO.File]::ReadAllBytes("$pwd/$file")
 $pkg.Write("$pwd/$out")
 if($out -eq "c7400.anibnd.dcx"){python krak-ani.py; if($LASTEXITCODE){throw "compress"}}
 $check=[SoulsFormats.BND4]::Read("$pwd/$out")
 if($check.Files.Count -ne $pkg.Files.Count -or $pkg.Compression -ne $check.Compression){throw 'structure'}
 for($i=0;$i -lt $check.Files.Count;$i++){
  $x=$pkg.Files[$i];$y=$check.Files[$i]
  if($x.Name -ne $y.Name -or $x.ID -ne $y.ID -or ![Linq.Enumerable]::SequenceEqual[byte]($x.Bytes,$y.Bytes)){throw "diff $i"}
 }
 "$out verified $($check.Files.Count) $($check.Compression)"
}
Build-EmmaPackage (Resolve-Path ../../chr/c7400.anibnd.dcx).Path 'c7400.tae$' v3.tae c7400.anibnd.dcx

