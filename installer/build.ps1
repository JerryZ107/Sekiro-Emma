param([string]$Library='D:\game\mod\sekiro-bi-fork\tools.must-gitignore\Yabber 1.3.1\lib\SoulsFormats.dll',[string]$Output='Emma-Setup.exe')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:PATH="$(Resolve-Path ..);$env:PATH"
Add-Type -Path $Library
$engineRoot='D:/game/mod/sekiro-bi-fork/third_party/modengine'
$engine="$engineRoot/dinput8_modengine.dll"
if ((Get-FileHash $engine).Hash -ne '6EEEDBDAF656495922268D458E106ED9E646C350FBC57724A42CEBC0C3385505') { throw 'Unexpected ModEngine build' }
New-Item payload -ItemType Directory -Force | Out-Null
Copy-Item ../nativefinish/*.inc,../nativefinish/Emma.cpp,../nativefinish/build.cmd payload -Force
Copy-Item startup.inc payload -Force
Push-Location payload
try {
    & .\build.cmd setup
    if ($LASTEXITCODE -or !(Test-Path managed.dll)) { throw 'Combat DLL build failed' }
} finally { Pop-Location }

Add-Type -Path "$pwd/Hook3068.cs"
Add-Type -Path "$pwd/Petals.cs" -ReferencedAssemblies (@($Library)+(Get-ChildItem "$PSHOME/ref/*.dll").FullName)
$common=[IO.File]::ReadAllBytes((Resolve-Path ../../../sfx/sfxbnd_commoneffects.ffxbnd.dcx).Path)
$donor=([SoulsFormats.BND4]::Read($common).Files | Where-Object Name -like '*\f000300053.fxr').Bytes
[IO.File]::WriteAllBytes("$pwd/payload/revive.fxr",$donor)
node petals.mjs
if ($LASTEXITCODE) { throw 'Petal effect build failed' }
$effect=[IO.File]::ReadAllBytes("$pwd/payload/f000300953.fxr.new")
[IO.File]::WriteAllBytes("$pwd/payload/petals.base",[Petals]::Update($common,$effect,$false))
function Bundle($kind,$base,$source,$names) {
    $stock=[SoulsFormats.BND4]::Read((Resolve-Path $base).Path)
    $mod=[SoulsFormats.BND4]::Read((Resolve-Path $source).Path)
    $stock.Write("$pwd/payload/$kind.base",[SoulsFormats.DCX+Type]::SekiroDFLT)
    if ($kind -eq 'ai') {
        $stock=[SoulsFormats.BND4]::Read((Resolve-Path ../original.dcx).Path)
    }
    if ($kind -eq 'ani') {
        $strike=$mod.Files | Where-Object Name -like '*\a000_003068.hkx'
        $strike.Bytes=[Arc3068]::Build($strike.Bytes)
        # Include stock 3026 solely for migrating the two retired variants.
        $retired=$stock.Files | Where-Object Name -like '*\a000_003026.hkx'
        foreach ($suffix in 'old','new') {
            [IO.File]::WriteAllBytes("$pwd/payload/a000_003026.hkx.$suffix",$retired.Bytes)
        }
    }
    $changed=@()
    foreach ($item in $mod.Files) {
        $before=@($stock.Files | Where-Object Name -eq $item.Name)
        if ($before.Count -ne 1) { throw "Missing baseline $($item.Name)" }
        if ([Linq.Enumerable]::SequenceEqual[byte]($before[0].Bytes,$item.Bytes)) { continue }
        $leaf=[IO.Path]::GetFileName($item.Name)
        $changed+=$leaf
        [IO.File]::WriteAllBytes("$pwd/payload/$leaf.old",$before[0].Bytes)
        [IO.File]::WriteAllBytes("$pwd/payload/$leaf.new",$item.Bytes)
    }
    if ($stock.Files.Count -ne $mod.Files.Count -or (Compare-Object $names $changed)) { throw "Unexpected delta: $changed" }
}
Bundle ai ../script/aicommon.luabnd.dcx ../route60/ai.dcx @('740000_battle.lua','740000_logic.lua')
foreach ($map in 'm11_01_00_00.luabnd.dcx','m11_02_00_00.luabnd.dcx') {
    $stock=[SoulsFormats.BND4]::Read((Resolve-Path "../script/$map").Path)
    foreach ($scriptName in '740000_battle.lua','740000_logic.lua') {
        $entries=@($stock.Files | Where-Object Name -like "*\$scriptName")
        if ($entries.Count -ne 1 -or ![Linq.Enumerable]::SequenceEqual[byte]($entries[0].Bytes,[IO.File]::ReadAllBytes("$pwd/payload/$scriptName.old"))) { throw "Unexpected $map baseline" }
    }
    $stock.Write("$pwd/payload/$map.base",[SoulsFormats.DCX+Type]::SekiroDFLT)
}
. "$PSScriptRoot/stock-animation.ps1"
Bundle ani (Get-StockAnimation) ../nativefinish/ani.dcx @('c7400.tae','a000_003006.hkx','a000_003066.hkx','a000_003068.hkx','a000_003040.hkx','a000_003075.hkx')
# The project-root behavior bundle is a retired experiment. Verify the unpacked stock graph.
$beh=[SoulsFormats.BND4]::Read((Resolve-Path ../../../chr/c7400.behbnd.dcx).Path)
$graph=@($beh.Files | Where-Object Name -like '*\Behaviors\c9997.hkx')
if ($graph.Count -ne 1 -or ![Linq.Enumerable]::SequenceEqual[byte]($graph[0].Bytes,[IO.File]::ReadAllBytes("$pwd/../beh.bin"))) { throw 'Unexpected behavior baseline' }
$beh.Write("$pwd/payload/beh.base",[SoulsFormats.DCX+Type]::SekiroDFLT)
[IO.File]::WriteAllBytes("$pwd/payload/c9997.hkx.old",$graph[0].Bytes)
Push-Location ..
try {
    python behavior.py --revive installer/payload/c9997.hkx.new
    if ($LASTEXITCODE) { throw 'Reaction graph build failed' }
    python installer/test-ichimonji.py installer/payload/c9997.hkx.new
    if ($LASTEXITCODE) { throw 'Ichimonji graph verification failed' }
} finally { Pop-Location }
$known=Get-ChildItem ../*/dinput8_Emma.dll,../route60/backup/dinput8_Emma.dll -File | Get-FileHash | Select-Object -ExpandProperty Hash | Sort-Object -Unique
[IO.File]::WriteAllText("$pwd/payload/known-dlls",($known -join "`n"),[Text.Encoding]::ASCII)
$resources=Get-ChildItem payload/*.new,payload/*.old,payload/*.base | ForEach-Object { "/resource:$($_.FullName),$($_.Name)" }
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /platform:x64 /target:winexe /codepage:65001 /r:System.Xml.Linq.dll "/out:$Output" "/reference:$Library" "/resource:$Library,SoulsFormats.dll" /resource:payload/managed.dll,combat /resource:../nativefinish/dinput8_Emma.dll,legacy "/resource:$engine,engine" "/resource:$engineRoot/modengine.ini,modengine.ini" /resource:payload/known-dlls,known-dlls @resources Setup.cs Instances.cs Petals.cs Cleanup.cs InstallerWindow.cs Loader.cs Transactions.cs Tae.cs StartupCache.cs
if ($LASTEXITCODE) { throw 'Setup build failed' }
Get-Item -LiteralPath $Output
