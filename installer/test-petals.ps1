#Requires -Version 7.2
# Compare a previous effects bundle (e.g. an Emma-backups file) with an upgrade.
param(
    [Parameter(Mandatory)][string]$Previous,
    [Parameter(Mandatory)][string]$Installed,
    [string]$Library='D:\game\mod\sekiro-bi-fork\tools.must-gitignore\Yabber 1.3.1\lib\SoulsFormats.dll'
)
$ErrorActionPreference='Stop'
$env:PATH="$(Resolve-Path "$PSScriptRoot/..");$env:PATH"
Add-Type -Path $Library
$before=[SoulsFormats.BND4]::Read((Resolve-Path -LiteralPath $Previous).Path)
$after=[SoulsFormats.BND4]::Read((Resolve-Path -LiteralPath $Installed).Path)
$name='f000300953.fxr'
$effect=[IO.File]::ReadAllBytes("$PSScriptRoot/payload/$name.new")
if ($before.Files.Count -ne $after.Files.Count) { throw 'Bundle entry count changed' }
$found=0
for ($i=0; $i -lt $before.Files.Count; $i++) {
    $old=$before.Files[$i]
    $new=$after.Files[$i]
    if ($old.ID -ne $new.ID -or $old.Name -cne $new.Name -or $old.Flags -ne $new.Flags) {
        throw "Entry metadata changed at $i"
    }
    $expected=$old.Bytes
    if ([IO.Path]::GetFileName($new.Name) -eq $name) {
        $found++
        $expected=$effect
    }
    if (![Linq.Enumerable]::SequenceEqual[byte]($expected,$new.Bytes)) {
        throw "Unexpected contents in $($new.Name)"
    }
}
if ($found -ne 1) { throw "Expected one $name, found $found" }
"Verified $name and $($after.Files.Count-1) unchanged entries in $Installed"
