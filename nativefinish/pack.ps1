$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$lib='D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib'
Add-Type -Path "$lib/SoulsFormats.dll"
function Build-EmmaV5($source,$out,$changes) {
 $pkg=[SoulsFormats.BND4]::Read("$pwd/$source")
 foreach($k in $changes.Keys){
  $m=@($pkg.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq $k })
  if($m.Count -ne 1){throw "missing $k"}
  $m[0].Bytes=[IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $changes[$k]).Path)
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
$src='../thirds/ani.dcx'
$orig=[SoulsFormats.BND4]::Read("$pwd/$src")
$tae=@($orig.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq 'c7400.tae' })
if($tae.Count -ne 1 -or ![Linq.Enumerable]::SequenceEqual[byte]($tae[0].Bytes,[IO.File]::ReadAllBytes("$pwd/../thirds/updated.tae"))){throw 'baseline'}
$changes=@{'c7400.tae'='updated.tae';'a000_003075.hkx'='../instant/instant.hkx'}
$temp=[IO.Directory]::CreateTempSubdirectory('emma-clips-').FullName
try {
 $skeleton=@($orig.Files | Where-Object Name -like '*\skeleton.hkx')
 if ($skeleton.Count -ne 1) { throw 'Missing Emma skeleton' }
 [IO.File]::WriteAllBytes("$temp/skeleton.hkx",$skeleton[0].Bytes)
 foreach ($id in 3006,3066,3060,3080) {
  $name="a000_00$id.hkx"
  $clip=@($orig.Files | Where-Object Name -like "*\$name")
  if ($clip.Count -ne 1) { throw "Missing $id" }
  [IO.File]::WriteAllBytes("$temp/source.hkx",$clip[0].Bytes)
  Push-Location ..
  try {
   $module=if ($id -in 3060,3080) {'nativefinish.sheath_clip'} else {'nativefinish.retime3006'}
   python -m $module "$temp/source.hkx" "$temp/$name" $id
   if ($LASTEXITCODE) { throw "$id resampling failed" }
  } finally { Pop-Location }
  $changes[$name]="$temp/$name"
 }
 Build-EmmaV5 $src ani.dcx $changes
} finally {
 foreach ($leaf in 'source.hkx','skeleton.hkx','a000_003006.hkx','a000_003066.hkx','a000_003060.hkx','a000_003080.hkx') {
  Remove-Item -LiteralPath "$temp/$leaf" -ErrorAction SilentlyContinue
 }
 Remove-Item -LiteralPath $temp
}
