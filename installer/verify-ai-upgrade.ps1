#Requires -Version 7.2
param([Parameter(Mandatory)][string]$Backup,[string]$GameRoot="$PSScriptRoot/../../..",
      [string]$ModDirectory="mods", [switch]$SheathChange, [switch]$AnimationOnly,
      [string]$Library="D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib/SoulsFormats.dll")
$ErrorActionPreference="Stop"
$root=(Resolve-Path $GameRoot).Path
$dir=(Resolve-Path $Backup).Path
$repo=(Resolve-Path "$PSScriptRoot/..").Path
$env:PATH="$repo;$env:PATH"
Add-Type -Path $Library
$ai="$ModDirectory/script/aicommon.luabnd.dcx"
$files=@($ai,"$ModDirectory/chr/c7400.anibnd.dcx","$ModDirectory/chr/c7400.behbnd.dcx","$ModDirectory/sfx/sfxbnd_commoneffects.ffxbnd.dcx","$ModDirectory/script/m11_01_00_00.luabnd.dcx","$ModDirectory/script/m11_02_00_00.luabnd.dcx",'Emma-data/install.xml','Emma-data/Emma.exe','dinput8_Emma.dll','modengine.ini')
foreach($file in $files){if((Get-FileHash "$dir/$([IO.Path]::GetFileName($file))").Hash -ne (Get-FileHash "$root/$file").Hash){"changed $file"}}
$old=[SoulsFormats.BND4]::Read("$dir/aicommon.luabnd.dcx")
$new=[SoulsFormats.BND4]::Read("$root/$ai")
if($old.Files.Count -ne $new.Files.Count){throw 'entry count'}
for($i=0;$i -lt $old.Files.Count;$i++){
 $a=$old.Files[$i];$z=$new.Files[$i];$name=[IO.Path]::GetFileName($a.Name)
 if($a.Name -ne $z.Name -or $a.ID -ne $z.ID){throw 'metadata'}
 $expected=$a.Bytes
 if($name -eq '740000_battle.lua'){$expected=[IO.File]::ReadAllBytes("$repo/route60/ai.lua")}
 if($name -eq '740000_logic.lua'){$expected=[IO.File]::ReadAllBytes("$repo/route60/logic.lua")}
 if(![Linq.Enumerable]::SequenceEqual[byte]($expected,$z.Bytes)){throw "difference $name"}
}
"Verified $i entries"
if($AnimationOnly -and (Get-FileHash "$root/$ai").Hash -ne (Get-FileHash "$dir/aicommon.luabnd.dcx").Hash){throw 'Unexpected AI change'}
if($SheathChange -or $AnimationOnly){
 $old=[SoulsFormats.BND4]::Read("$dir/c7400.anibnd.dcx")
 $new=[SoulsFormats.BND4]::Read("$root/$ModDirectory/chr/c7400.anibnd.dcx")
 if($old.Files.Count -ne $new.Files.Count){throw 'animation entry count'}
 $changed=@()
 for($i=0;$i -lt $old.Files.Count;$i++){
  $a=$old.Files[$i];$z=$new.Files[$i];$name=[IO.Path]::GetFileName($a.Name)
  if($a.Name -ne $z.Name -or $a.ID -ne $z.ID){throw 'animation metadata'}
  if(![Linq.Enumerable]::SequenceEqual[byte]($a.Bytes,$z.Bytes)){$changed+=$name}
 }
 $expectedNames=@('a000_003060.hkx','a000_003080.hkx')
 if(!$AnimationOnly){$expectedNames+='c7400.tae'}
 if(Compare-Object $changed $expectedNames){throw "Animation differences $changed"}
 "Verified $i animation entries, changes $changed"
}
if((Get-FileHash "$root/dinput8_Emma.dll").Hash -ne (Get-FileHash "$PSScriptRoot/payload/managed.dll").Hash){throw 'DLL mismatch'}
([xml](Get-Content "$root/Emma-data/install.xml" -Raw)).emma.instance|Format-Table dir,release
