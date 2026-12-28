$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$lib='D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib'
Add-Type -Path "$lib/SoulsFormats.dll"
function Build-EmmaV5($source,$out,$changes) {
 $pkg=[SoulsFormats.BND4]::Read("$pwd/$source")
 foreach($k in $changes.Keys){
  $m=@($pkg.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq $k })
  if($m.Count -ne 1){throw "missing $k"}
  $m[0].Bytes=[IO.File]::ReadAllBytes("$pwd/"+$changes[$k])
 }
 $pkg.Write("$pwd/$out")
 $r=[SoulsFormats.BND4]::Read("$pwd/$out")
 if($r.Files.Count -ne $pkg.Files.Count -or $pkg.Compression -ne $r.Compression){throw 'format'}
 for($i=0;$i -lt $r.Files.Count;$i++){
  $x=$pkg.Files[$i];$y=$r.Files[$i]
  if($x.ID -ne $y.ID -or $x.Name -ne $y.Name -or ![Linq.Enumerable]::SequenceEqual[byte]($x.Bytes,$y.Bytes)){throw "entry $i"}
 }
 "Checked $out $($r.Files.Count) files"
}
$src='../breathfx/ani.dcx'
$orig=[SoulsFormats.BND4]::Read("$pwd/$src")
$tae=@($orig.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq 'c7400.tae' })
if($tae.Count -ne 1 -or ![Linq.Enumerable]::SequenceEqual[byte]($tae[0].Bytes,[IO.File]::ReadAllBytes("$pwd/../breathfx/updated.tae"))){throw 'baseline'}
Build-EmmaV5 $src ani.dcx @{'c7400.tae'='updated.tae';'a000_003075.hkx'='../instant/instant.hkx'}
