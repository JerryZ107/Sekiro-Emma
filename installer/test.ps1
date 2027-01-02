param([string]$PreviousAi,[string]$SetupPath="$PSScriptRoot/Emma-Setup.exe")
$ErrorActionPreference='Stop'
$setup=$SetupPath
$repo=(Resolve-Path "$PSScriptRoot/..").Path
. "$PSScriptRoot/stock-animation.ps1"
$stockAnimation=Get-StockAnimation
$env:PATH="$repo;$env:PATH"
Add-Type -Path 'D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib/SoulsFormats.dll'
$box=Join-Path ([IO.Path]::GetTempPath()) ("Emma-"+[guid]::NewGuid().ToString("N"))
New-Item "$box/other/script","$box/other/chr" -Type Directory | Out-Null
function RunSetup($mode,$code=0,$backup="") {
    $p=Start-Process $setup -ArgumentList "$mode ""$box"" $backup" -NoNewWindow -PassThru -Wait -RedirectStandardError "$box/error.log" -RedirectStandardOutput "$box/out.log"
    if ($p.ExitCode -and $p.ExitCode -ne $code) { Get-Content "$box/error.log" }
    if ($p.ExitCode -ne $code) { throw "$mode returned $($p.ExitCode)" }
}
function Hash($file) { (Get-FileHash $file).Hash }
function Assert($condition,$message) { if (!$condition) { throw $message } }
function ChangeEntry($path,$name) {
    $b=[SoulsFormats.BND4]::Read($path)
    $f=@($b.Files | Where-Object Name -like "*\$name")
    Assert ($f.Count -eq 1) $name
    $f[0].Bytes=[byte[]](1,2,3,4)
    $b.Write($path)
}
$ai="$box/other/script/aicommon.luabnd.dcx"
$ani="$box/other/chr/c7400.anibnd.dcx"
$beh="$box/other/chr/c7400.behbnd.dcx"
$sfx="$box/other/sfx/sfxbnd_commoneffects.ffxbnd.dcx"
$dll="$box/dinput8_Emma.dll"
try {
    New-Item "$box/sekiro.exe" -Type File | Out-Null
    Copy-Item "$repo/oo2core_6_win64.dll" $box
    RunSetup install
    Assert ((Hash "$box/dinput8.dll") -eq (Hash 'D:/game/mod/sekiro-bi-fork/third_party/modengine/dinput8_modengine.dll')) 'standalone engine'
    Assert ((Get-Content "$box/modengine.ini" -Raw).Contains('dinput8_Emma.dll')) 'standalone chain'
    Assert (!(Test-Path "$box/Emma-backups/history")) 'no backup manager history'
    RunSetup restore 1
    RunSetup purge 1
    RunSetup uninstall
    Assert (!(Test-Path "$box/dinput8.dll") -and !(Test-Path "$box/modengine.ini")) 'standalone removal'
    Assert (!(Test-Path "$box/mods") -and !(Test-Path "$box/Emma-data")) 'created empty directories removed'
    $pending="$box/Emma-backups/pending.xml"
    $staged="$box/dinput8.dll"
    Copy-Item "$repo/nativefinish/dinput8_Emma.dll" $staged
    '<batch><file path="dinput8.dll" before="-" after="{0}" /></batch>' -f (Hash $staged) | Set-Content $pending -Encoding utf8
    RunSetup check 1
    Assert (Test-Path $staged) 'check should not recover'
    RunSetup recover
    Assert (!(Test-Path $staged) -and !(Test-Path $pending)) 'recover interrupted install'
    $foreign="$box/otherPlugin.dll"
    Copy-Item "$repo/nativefinish/dinput8_Emma.dll" $foreign
    Copy-Item "$repo/oo2core_6_win64.dll" "$box/dinput8.dll"
    $proxyHash=Hash "$box/dinput8.dll"
    '[misc]', 'chainDInput8DLLPath="\otherPlugin.dll"' | Set-Content "$box/modengine.ini"
    $originalIni=Hash "$box/modengine.ini"
    RunSetup install
    RunSetup install
    Assert ((Hash "$box/Emma-data/previous.dll") -eq $proxyHash) 'previous loader'
    Assert ((Get-Content "$box/Emma-data/chain.txt" -Encoding Unicode).Count -eq 2) 'preserve both chains'
    RunSetup uninstall
    Assert ((Hash "$box/dinput8.dll") -eq $proxyHash -and (Hash "$box/modengine.ini") -eq $originalIni) 'loader rollback'
    Remove-Item -LiteralPath "$box/dinput8.dll"
    $ini="[misc]`nchainDInput8DLLPath=`"`"`n[files]`nuseModOverrideDirectory=0`nmodOverrideDirectory=`"\中文目录`""
    $ini | Set-Content "$box/modengine.ini" -Encoding utf8
    RunSetup install
    Assert (Test-Path "$box/中文目录/chr/c7400.anibnd.dcx") 'Chinese UTF-8 path'
    Add-Content "$box/modengine.ini" '; keep this'
    RunSetup uninstall
    $result=Get-Content "$box/modengine.ini" -Raw
    Assert ($result.Contains('useModOverrideDirectory=0') -and $result.Contains('; keep this') -and !$result.Contains('dinput8_Emma.dll')) 'ini reverse edit'
    "useModOverrideDirectory=1`nmodOverrideDirectory=""\other""" | Set-Content "$box/modengine.ini"
    RunSetup check
    Assert (!(Test-Path "$box/Emma-data/install.xml")) 'check wrote data'
    RunSetup install
    $graph=([SoulsFormats.BND4]::Read($beh).Files | Where-Object Name -like '*\c9997.hkx').Bytes
    Assert ([Text.Encoding]::ASCII.GetString($graph).Contains('Fire("W_SpecialPoisonReaction")')) 'revival event missing'
    ChangeEntry $ani a000_003061.hkx
    RunSetup uninstall
    Assert (!(Test-Path $beh)) 'behavior bundle undo'
    Assert (!(Test-Path $sfx)) 'petals bundle undo'
    Copy-Item "$repo/../../chr/c7400.behbnd.dcx" $beh
    ChangeEntry $beh c9997.hkx
    $conflict=Hash $beh
    RunSetup check
    Assert ((Hash $beh) -eq $conflict) 'read-only conflict check'
    RunSetup install
    Assert ((Hash $beh) -ne $conflict -and (Hash "$box/Emma-backups/$conflict") -eq $conflict) 'backup before graph replacement'
    RunSetup install
    RunSetup uninstall
    Assert ((Hash $beh) -eq $conflict) 'restore foreign behavior graph'
    Remove-Item -LiteralPath $beh
    $retained=[SoulsFormats.BND4]::Read($ani)
    Assert ($retained.Files.Count -eq 161 -and ($retained.Files | Where-Object Name -like '*\a000_003061.hkx').Bytes.Length -eq 4) 'created bundle undo'
    Remove-Item -LiteralPath $ani
    RunSetup install
    $maps='m11_01_00_00.luabnd.dcx','m11_02_00_00.luabnd.dcx'
    foreach ($map in $maps) {
        $installed=[SoulsFormats.BND4]::Read("$box/other/script/$map")
        $stock=[SoulsFormats.BND4]::Read("$repo/script/$map")
        Assert ($installed.Files.Count -eq $stock.Files.Count) "map count $map"
        for ($i=0;$i -lt $stock.Files.Count;$i++) {
            $src=$stock.Files[$i]
            $dst=$installed.Files[$i]
            $leaf=[IO.Path]::GetFileName($src.Name)
            $expected=$src.Bytes
            if ($leaf -like '740000_*') { $expected=[IO.File]::ReadAllBytes("$PSScriptRoot/payload/$leaf.new") }
            Assert ($src.ID -eq $dst.ID -and $src.Name -eq $dst.Name -and $src.Flags -eq $dst.Flags -and [Linq.Enumerable]::SequenceEqual[byte]($expected,$dst.Bytes)) "map contents $map $leaf"
        }
    }
    $one=Get-Item $ai
    Assert ((Hash $sfx) -eq (Hash "$repo/installer/payload/petals.base")) 'stock petals install'
    # A missing stock effects bundle has no prior input to parse or restore.
    Remove-Item -LiteralPath $sfx
    $repair=Start-Process "$box/Emma-data/Emma.exe" -ArgumentList startup -PassThru -WindowStyle Hidden
    # Successful startup repair prompts for one restart. Dismiss only this test worker.
    for ($i=0; $i -lt 150 -and !$repair.WaitForExit(100); $i++) {
        $repair.Refresh()
        if ($repair.MainWindowTitle -eq '杀死一只知更鸟') {
            $repair.CloseMainWindow() | Out-Null
            break
        }
    }
    if (!$repair.WaitForExit(5000)) { $repair.Kill(); throw 'repair timeout' }
    Assert ($repair.ExitCode -eq 0 -and (Hash $sfx) -eq (Hash "$repo/installer/payload/petals.base")) 'startup petals repair'
    Assert ([SoulsFormats.BND4]::Read($ai).Files.Count -eq 108) 'vanilla AI'
    RunSetup install
    Assert ((Get-Item $ai).LastWriteTimeUtc -eq $one.LastWriteTimeUtc) 'repeat write'
    function Measure-Startup {
        $time=[Diagnostics.Stopwatch]::StartNew()
        $worker=Start-Process "$box/Emma-data/Emma.exe" -ArgumentList startup -PassThru -WindowStyle Hidden
        if (!$worker.WaitForExit(10000)) { $worker.Kill(); throw 'startup timeout' }
        Assert ($worker.ExitCode -eq 0) 'startup check'
        $time.ElapsedMilliseconds
    }
    $probe=Join-Path $box 'cache-test.exe'
    Push-Location $box
    try {
        $vc='C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat'
        & cmd.exe /d /c ('call "{0}" >nul && cl /nologo /std:c++17 /O2 /MT /EHsc "{1}\cache-test.cpp"' -f $vc,$PSScriptRoot)
        Assert ($LASTEXITCODE -eq 0) 'compile native cache test'
    } finally { Pop-Location }
    & $probe $box
    Assert ($LASTEXITCODE -eq 0) 'native startup immediately after install'
    [IO.File]::WriteAllText("$box/Emma-data/startup.cache","incomplete")
    & $probe $box
    Assert ($LASTEXITCODE -eq 1) 'reject incomplete startup cache'
    $cold=Measure-Startup
    $stamp=Hash "$box/Emma-data/startup.cache"
    $warm=Measure-Startup
    "Startup helper cold $cold ms, cached $warm ms"
    Assert ((Hash "$box/Emma-data/startup.cache") -eq $stamp) 'repeat stamp'
    (Get-Item $ai).LastWriteTimeUtc=[DateTime]::UtcNow.AddMinutes(-3)
    & $probe $box
    Assert ($LASTEXITCODE -eq 1) 'native invalidation after AI timestamp changed'
    Measure-Startup | Out-Null
    & $probe $box
    Assert ($LASTEXITCODE -eq 0) 'native match after helper verification'

    Assert ((Hash "$box/Emma-data/startup.cache") -ne $stamp) 'cache invalidation'
    RunSetup uninstall
    foreach ($path in $ai,$ani,$dll,$sfx,"$box/Emma-data/Emma.exe") {
        Assert (!(Test-Path $path)) "uninstall residue $path"
    }

    foreach ($map in $maps) {
        $path="$box/other/script/$map"
        Assert (!(Test-Path $path)) "map uninstall $map"
        $stub=[SoulsFormats.BND4]::Read("$repo/script/$map")
        $stub.Files.RemoveAll([Predicate[SoulsFormats.BinderFile]]{param($f) $f.Name -like '*.lua'}) | Out-Null
        $stub.Write($path,[SoulsFormats.DCX+Type]::SekiroDFLT)
    }
    $stubs=@($maps | ForEach-Object {Hash "$box/other/script/$_"})
    RunSetup install
    RunSetup uninstall
    for ($i=0;$i -lt $maps.Count;$i++) {
        $path="$box/other/script/$($maps[$i])"
        Assert ((Hash $path) -eq $stubs[$i]) 'centralized map changed'
        Remove-Item -LiteralPath $path
    }
    # Change an event parameter in an unrelated action before and after install.
    function Set-ActionByte([string]$file,[long]$id,[byte]$marker) {
        $pkg=[SoulsFormats.BND4]::Read($file)
        $data=($pkg.Files | Where-Object Name -like '*\c7400.tae').Bytes
        $table=[BitConverter]::ToInt32($data,88)
        $count=[BitConverter]::ToInt32($data,84)
        for ($i=0;$i -lt $count;$i++) {
            $row=$table+16*$i
            if ([BitConverter]::ToInt64($data,$row) -ne $id) {continue}
            $descriptor=[BitConverter]::ToInt32($data,$row+8)
            $events=[BitConverter]::ToInt32($data,$descriptor)
            $payload=[BitConverter]::ToInt32($data,$events+16)
            $data[$payload+16]=$marker
            $pkg.Write($file)
            return
        }
        throw "Missing action $id"
    }
    Copy-Item $stockAnimation $ani
    Set-ActionByte $ani 505403 211
    RunSetup install
    $installed=[SoulsFormats.BND4]::Read($ani)
    $tae=($installed.Files | Where-Object Name -like '*\c7400.tae').Bytes
    $expectedMerged="$box/merged.dcx"
    Copy-Item "$repo/nativefinish/ani.dcx" $expectedMerged
    Set-ActionByte $expectedMerged 505403 211
    $mergedTae=([SoulsFormats.BND4]::Read($expectedMerged).Files | Where-Object Name -like '*\c7400.tae').Bytes
    Assert ([Linq.Enumerable]::SequenceEqual[byte]($tae,$mergedTae)) 'TAE merge'
    $arc=($installed.Files | Where-Object Name -like '*\a000_003068.hkx').Bytes
    $stock=([SoulsFormats.BND4]::Read($stockAnimation).Files | Where-Object Name -like '*\a000_003068.hkx').Bytes
    $fast=($installed.Files | Where-Object Name -like '*\a000_003006.hkx').Bytes
    Assert ([BitConverter]::ToInt32($fast,312) -eq 84) '3006 compressed opening'
    $at=47856
    $copy=[byte[]]$arc.Clone()
    for ($i=15;$i -lt 95;$i++) {
        $p=$at+16*$i
        $a=0.0
        $b=0.0
        foreach ($axis in 0,8) {
            $q=$p+$axis
            $a+=[Math]::Pow(([BitConverter]::ToSingle($arc,$q)-[BitConverter]::ToSingle($arc,$q-16)),2)
            $b+=[Math]::Pow(([BitConverter]::ToSingle($stock,$q)-[BitConverter]::ToSingle($stock,$q-16)),2)
            [Array]::Copy($stock,$q,$copy,$q,4)
        }
        Assert ([Math]::Abs($a-$b) -lt 0.00001) "3068 travel frame $i"
    }
    Assert ([Linq.Enumerable]::SequenceEqual[byte]($copy,$stock)) 'only X/Z past frame 14 changed'
    $cut=[BitConverter]::ToSingle($arc,$at+23*16)
    Assert ($cut -gt -0.7 -and $cut -lt 0) '3068 arcs inward before hit'
    Set-ActionByte $ani 505403 212
    RunSetup uninstall
    $expected="$box/expected.dcx"
    Copy-Item $stockAnimation $expected
    Set-ActionByte $expected 505403 212
    $expectedTae=([SoulsFormats.BND4]::Read($expected).Files | Where-Object Name -like '*\c7400.tae').Bytes
    $actualTae=([SoulsFormats.BND4]::Read($ani).Files | Where-Object Name -like '*\c7400.tae').Bytes
    Assert ([Linq.Enumerable]::SequenceEqual[byte]($actualTae,$expectedTae)) 'TAE undo preserves foreign action'
    $stock26=([SoulsFormats.BND4]::Read($expected).Files | Where-Object Name -like '*\a000_003026.hkx').Bytes
    $restored26=([SoulsFormats.BND4]::Read($ani).Files | Where-Object Name -like '*\a000_003026.hkx').Bytes
    Assert ([Linq.Enumerable]::SequenceEqual[byte]($stock26,$restored26)) 'restore 3026 on uninstall'
    $stock06=([SoulsFormats.BND4]::Read($expected).Files | Where-Object Name -like '*\a000_003006.hkx').Bytes
    $restored06=([SoulsFormats.BND4]::Read($ani).Files | Where-Object Name -like '*\a000_003006.hkx').Bytes
    Assert ([Linq.Enumerable]::SequenceEqual[byte]($stock06,$restored06)) 'restore 3006 on uninstall'
    Set-ActionByte $ani 3026 219
    RunSetup check
    ChangeEntry $ani a000_003068.hkx
    Set-ActionByte $ani 3040 219
    Copy-Item $ani $expected -Force
    Copy-Item "$repo/original.dcx" $ai
    ChangeEntry $ai 740000_battle.lua
    $originalAi=Hash $ai
    RunSetup check
    Assert ((Hash $ani) -eq (Hash $expected)) 'read-only animation check'
    RunSetup install
    Assert ((Hash $ani) -ne (Hash $expected) -and (Hash $ai) -ne $originalAi) 'apply conflicts'
    Set-ActionByte $ani 505403 213
    Set-ActionByte $expected 505403 213
    ChangeEntry $ai goal_list.lua
    RunSetup install
    RunSetup uninstall
    $actual=[SoulsFormats.BND4]::Read($ani)
    $prior=[SoulsFormats.BND4]::Read($expected)
    foreach ($leaf in 'c7400.tae','a000_003068.hkx') {
        $a=($actual.Files | Where-Object Name -like "*\$leaf").Bytes
        $b=($prior.Files | Where-Object Name -like "*\$leaf").Bytes
        Assert ([Linq.Enumerable]::SequenceEqual[byte]($a,$b)) "restore foreign $leaf"
    }
    foreach ($leaf in '740000_battle.lua','goal_list.lua') {
        Assert (([SoulsFormats.BND4]::Read($ai).Files | Where-Object Name -like "*\$leaf").Bytes.Length -eq 4) "restore $leaf"
    }
    Copy-Item "$repo/original.dcx" $ai
    Copy-Item $stockAnimation $ani
    ChangeEntry $ai goal_list.lua
    $first=Hash $ai
    $second=Hash $ani
    Copy-Item "$repo/nativefinish/dinput8_Emma.dll" $dll
    $lock=[IO.File]::Open($dll,'Open','Read','Read')
    try { RunSetup install 1 } finally { $lock.Dispose() }
    Assert ((Hash $ai) -eq $first -and (Hash $ani) -eq $second -and !(Test-Path "$box/Emma-data/Emma.exe")) 'rollback'
    Assert (!(Test-Path "$box/Emma-data")) 'rollback folder residue'
    Remove-Item -LiteralPath $dll
    RunSetup install
    Assert (([SoulsFormats.BND4]::Read($ai).Files | Where-Object Name -like '*\goal_list.lua').Bytes.Length -eq 4) 'merge preservation'
    Assert ([SoulsFormats.BND4]::Read($ani).Compression -eq 'SekiroDFLT') 'compression'
    RunSetup uninstall
    Assert ((Hash $ai) -eq $first -and (Hash $ani) -eq $second) 'restore original'
    RunSetup install
    ChangeEntry $ai common_battle_func.lua
    RunSetup uninstall
    $restored=[SoulsFormats.BND4]::Read($ai)
    Assert (($restored.Files | Where-Object Name -like '*\common_battle_func.lua').Bytes.Length -eq 4) 'uninstall preservation'
    Assert (($restored.Files | Where-Object Name -like '*\740000_battle.lua').Bytes.Length -eq 38259) 'undo AI'

    RunSetup install
    Copy-Item "$repo/original.dcx" $ai -Force
    ChangeEntry $ai common_battle_func.lua
    $replacement=Hash $ai
    RunSetup install
    RunSetup uninstall
    Assert ((Hash $ai) -eq $replacement) 'replaced mod baseline'

    RunSetup install
    ChangeEntry $ai goal_list.lua
    $partial=[SoulsFormats.BND4]::Read($ai)
    $partial.Files.Remove(($partial.Files | Where-Object Name -like '*\740000_logic.lua')) | Out-Null
    $partial.Write($ai)
    RunSetup install
    RunSetup uninstall
    Assert (([SoulsFormats.BND4]::Read($ai).Files | Where-Object Name -like '*\goal_list.lua').Bytes.Length -eq 4) 'partial remerge'

    Assert (!([SoulsFormats.BND4]::Read($ai).Files | Where-Object Name -like '*\740000_logic.lua')) 'removed logic stays absent'
    Copy-Item "$repo/nativefinish/ani.dcx" $ani -Force
    ChangeEntry $ani c7400.tae
    $conflict=Hash $ani
    $base=Hash $ai
    RunSetup install 1
    Assert ((Hash $ai) -eq $base -and (Hash $ani) -eq $conflict -and !(Test-Path $dll)) 'partial publication'
    Copy-Item "$repo/route60/ai.dcx" $ai -Force
    Copy-Item "$repo/nativefinish/ani.dcx" $ani -Force
    Copy-Item "$repo/nativefinish/dinput8_Emma.dll" $dll
    if ($PreviousAi) {
        Copy-Item -LiteralPath $PreviousAi -Destination $ai -Force
        $prior=Hash $ai
        RunSetup install
        $merged=[SoulsFormats.BND4]::Read($ai)
        $previous=[SoulsFormats.BND4]::Read((Resolve-Path $PreviousAi).Path)
        Assert ($merged.Files.Count -eq $previous.Files.Count) 'route60 entry count'
        $changed=0
        for ($i=0;$i -lt $merged.Files.Count;$i++) {
            $file=$merged.Files[$i]
            $original=$previous.Files[$i]
            Assert ($file.ID -eq $original.ID -and $file.Name -eq $original.Name) 'route60 metadata'
            $expected=$original.Bytes
            if ($file.Name -like '*\740000_battle.lua') {
                $expected=[IO.File]::ReadAllBytes("$repo/route60/ai.lua")
                $changed++
            } elseif ($file.Name -like '*\740000_logic.lua') {
                $expected=[IO.File]::ReadAllBytes("$repo/route60/logic.lua")
                $changed++
            }
            Assert ([Linq.Enumerable]::SequenceEqual[byte]($file.Bytes,$expected)) $file.Name
        }
        Assert ($changed -eq 2) 'route60 upgrade'
        RunSetup uninstall
        Assert (([SoulsFormats.BND4]::Read($ai).Files | Where-Object Name -like '*\740000_battle.lua').Bytes.Length -eq 38259) 'route60 cleanup'
        Copy-Item "$repo/route60/ai.dcx" $ai -Force
    }
    RunSetup install
    Assert ((Hash $ai) -eq (Hash "$repo/route60/ai.dcx")) 'preinstalled AI'
    RunSetup uninstall
    Assert (!(Test-Path $dll)) 'legacy dll removed in one step'
    Assert ((Test-Path "$box/other/script") -and (Test-Path "$box/other/chr")) 'existing directories preserved'
    $cleanAi=[SoulsFormats.BND4]::Read($ai)
    Assert (($cleanAi.Files | Where-Object Name -like '*\740000_battle.lua').Bytes.Length -eq 38259) 'manual AI restored'
    RunSetup uninstall
    Copy-Item "$repo/nativefinish/dinput8_Emma.dll" $dll
    RunSetup uninstall
    Assert (!(Test-Path $dll)) 'manual uninstall without journal'
    RunSetup install
    RunSetup uninstall
    Assert (!(Test-Path $dll) -and !(Test-Path "$box/Emma-data")) 'purge with journal'
    Set-Content -LiteralPath $dll -Value 'not an Emma DLL'
    $unknown=Hash $dll
    RunSetup uninstall 1
    Assert ((Hash $dll) -eq $unknown) 'preserve unknown DLL'
    New-Item "$box/other/sfx" -ItemType Directory -Force | Out-Null
    $fx=[SoulsFormats.BND4]::Read("$PSScriptRoot/payload/petals.base")
    $keep=@($fx.Files | Where-Object Name -match 'f000300(953|053)\.fxr$')
    $fx.Files.Clear()
    foreach ($entry in $keep) { $fx.Files.Add($entry) }
    $fx.Write($sfx,[SoulsFormats.DCX+Type]::SekiroDFLT)
    ChangeEntry $sfx f000300953.fxr
    RunSetup install
    Assert ((Hash $dll) -ne $unknown) 'managed component replacement'
    Assert (([SoulsFormats.BND4]::Read($sfx).Files | Where-Object Name -like '*953.fxr').Bytes.Length -gt 4) 'replace foreign effect'
    $fx=[SoulsFormats.BND4]::Read($sfx)
    ($fx.Files | Where-Object Name -like '*053.fxr').Bytes=[byte[]](5,6,7)
    $fx.Write($sfx,[SoulsFormats.DCX+Type]::SekiroDFLT)
    RunSetup uninstall
    Assert ((Hash $dll) -eq $unknown) 'restore foreign component'
    $fx=[SoulsFormats.BND4]::Read($sfx)
    Assert (($fx.Files | Where-Object Name -like '*953.fxr').Bytes.Length -eq 4 -and ($fx.Files | Where-Object Name -like '*053.fxr').Bytes.Length -eq 3) 'restore effect and preserve later edits'
    'Emma setup tests passed'

} finally {
    if ((Split-Path $box -Leaf) -match '^Emma-[0-9a-f]{32}$' -and (Split-Path $box) -eq [IO.Path]::GetTempPath().TrimEnd('\')) {
        Remove-Item -LiteralPath $box -Recurse -Force
    }
}
