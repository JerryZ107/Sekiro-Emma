#Requires -Version 7.2
# Read back local build outputs after installing. Use -ExactTimeline only
# when no other mod contributes actions to c7400.tae.
param(
    [string]$Game = "$PSScriptRoot/../../..",
    [string]$Mod = 'mods',
    [string]$Library = 'D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib/SoulsFormats.dll',
    [switch]$ExactTimeline
)
$ErrorActionPreference = 'Stop'
$Game = (Resolve-Path -LiteralPath $Game).Path
$repo = (Resolve-Path "$PSScriptRoot/..").Path
$env:PATH = "$repo;$env:PATH"
Add-Type -Path $Library
function Assert-CombatEntry($bundle,$name,$expected) {
    $package = [SoulsFormats.BND4]::Read("$Game/$Mod/$bundle")
    $items = @($package.Files | Where-Object Name -like "*\$name")
    if ($items.Count -ne 1 -or ![Linq.Enumerable]::SequenceEqual[byte](
        $items[0].Bytes,[IO.File]::ReadAllBytes("$repo/$expected"))) {
        throw "Mismatch in $bundle ($name)"
    }
    "Verified $name"
}
function Assert-CombatFile($installed,$built) {
    if ((Get-FileHash -LiteralPath "$Game/$installed").Hash -ne
        (Get-FileHash -LiteralPath "$PSScriptRoot/$built").Hash) {
        throw "Mismatch in $installed"
    }
    "Verified $installed"
}
Assert-CombatEntry script/aicommon.luabnd.dcx 740000_battle.lua route60/ai.lua
Assert-CombatEntry script/aicommon.luabnd.dcx 740000_logic.lua route60/logic.lua
Assert-CombatEntry sfx/sfxbnd_commoneffects.ffxbnd.dcx f000300953.fxr installer/payload/f000300953.fxr.new
Assert-CombatEntry chr/c7400.behbnd.dcx c9997.hkx installer/payload/c9997.hkx.new
Assert-CombatEntry chr/c7400.anibnd.dcx a000_003006.hkx installer/payload/a000_003006.hkx.new
Assert-CombatEntry chr/c7400.anibnd.dcx a000_003066.hkx installer/payload/a000_003066.hkx.new
Assert-CombatEntry chr/c7400.anibnd.dcx a000_003060.hkx installer/payload/a000_003060.hkx.new
Assert-CombatEntry chr/c7400.anibnd.dcx a000_003080.hkx installer/payload/a000_003080.hkx.new
if ($ExactTimeline) {
    Assert-CombatEntry chr/c7400.anibnd.dcx c7400.tae nativefinish/updated.tae
}
Assert-CombatFile dinput8_Emma.dll payload/managed.dll
Assert-CombatFile Emma-data/Emma.exe Emma-Setup.exe
