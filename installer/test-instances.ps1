#Requires -Version 7.2
param([string]$SetupPath="$PSScriptRoot/Emma-Setup.exe",[string]$Previous)
$ErrorActionPreference='Stop'
$box=[IO.Directory]::CreateTempSubdirectory('Emma multi ').FullName
$repo=(Resolve-Path "$PSScriptRoot/..").Path
$xml="$box/Emma-data/install.xml"
$tag='.emma-instance'
$ai='script/aicommon.luabnd.dcx'
function Assert($ok,$name) { if (!$ok) { throw "$name ($box)" } }
function Digest($file) { (Get-FileHash -LiteralPath $file).Hash }
function Journal { ([xml](Get-Content -LiteralPath $xml -Raw)).emma }
function Invoke-Setup($mode,$dirs='',$expected=0,$tool=$SetupPath,$token='') {
    $start=[Diagnostics.ProcessStartInfo]::new($tool)
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.WindowStyle='Hidden'
    $start.RedirectStandardOutput=$start.RedirectStandardError=$true
    $start.StandardOutputEncoding=$start.StandardErrorEncoding=[Text.Encoding]::UTF8
    $start.Environment['EMMA_SELECTION']=$token
    if ($mode -eq 'startup') {
        $start.FileName="$box/Emma-data/Emma.exe"
        $start.Arguments='startup'
    } else { $start.Arguments="$mode ""$box"" $dirs" }
    $p=[Diagnostics.Process]::Start($start)
    $err=$p.StandardError.ReadToEndAsync()
    $out=$p.StandardOutput.ReadToEndAsync()
    if (!$p.WaitForExit(45000)) { $p.Kill(); throw "timeout $mode" }
    Assert ($p.ExitCode -eq $expected) "unexpected exit $($p.ExitCode) $mode $dirs $($err.Result)"
    Write-Host "$mode $dirs => $expected"
    if ($mode -eq 'scan') { return ([xml]$out.Result).scan }
}
Write-Host $box
New-Item -ItemType Directory "$box/mods/script","$box/otherMOD","$box/temp" | Out-Null
New-Item -ItemType File "$box/sekiro.exe" | Out-Null
Copy-Item "$repo/oo2core_6_win64.dll" $box
Copy-Item "$repo/script/aicommon.luabnd.dcx" "$box/mods/$ai"
$original=Digest "$box/mods/$ai"
'keep' | Set-Content "$box/mods/player.txt"
if ($Previous) { Invoke-Setup install '' 0 $Previous }
else {
    Invoke-Setup install
    [xml]$old=Get-Content -LiteralPath $xml -Raw
    $old.emma.RemoveChild($old.emma.instance) | Out-Null
    $old.emma.RemoveAttribute('format')
    $old.emma.RemoveAttribute('installs')
    [IO.File]::WriteAllText($xml,$old.OuterXml)
    Remove-Item -LiteralPath "$box/mods/$tag"
}
$patched=Digest "$box/mods/$ai"
Assert ($patched -ne $original) 'missing AI delta'
Rename-Item -LiteralPath "$box/mods" -NewName 'Mod 复兴'
Copy-Item -LiteralPath "$box/Mod 复兴" -Destination "$box/mods" -Recurse
$before=Digest $xml
$rows=Invoke-Setup scan
Assert ($rows.total -eq 2 -and 'otherMOD' -in $rows.folder.dir -and (Digest $xml) -eq $before) 'read-only scan/legacy copy'
Invoke-Setup uninstall '' 1
Invoke-Setup uninstall mods 0 $SetupPath $rows.token
Assert ((Digest "$box/mods/$ai") -eq $original -and (Digest "$box/Mod 复兴/$ai") -eq $patched) 'wrong partial restore'
Assert ((Digest "$box/Emma-data/Emma.exe") -eq (Digest $SetupPath)) 'upgrade did not replace old runtime'
Invoke-Setup startup '' 13
Invoke-Setup startup '' 13
Assert (!(Test-Path "$box/mods/$tag") -and (Digest "$box/mods/$ai") -eq $original) 'unwanted reinstall'
Rename-Item -LiteralPath "$box/Mod 复兴" -NewName 'Mod 改名'
Copy-Item -LiteralPath "$box/Mod 改名" -Destination "$box/modCopy" -Recurse
Invoke-Setup install 'mods otherMOD'
Assert ((Journal).instance.Count -eq 4 -and (Journal).installs -eq 2) 'batch installation'
Assert ((Digest "$box/Mod 改名/$tag") -ne (Digest "$box/modCopy/$tag")) 'copied identity'
$id=Digest "$box/mods/$tag"
Remove-Item -LiteralPath "$box/mods/$ai"
Invoke-Setup install mods
Assert ((Digest "$box/mods/$ai") -eq $patched) 'failed to repair a missing input'
$written=(Get-Item "$box/mods/$ai").LastWriteTimeUtc
Invoke-Setup install mods
Assert ((Journal).instance.Count -eq 4 -and (Journal).installs -eq 4 -and (Digest "$box/mods/$tag") -eq $id -and (Get-Item "$box/mods/$ai").LastWriteTimeUtc -eq $written) 'repeat install'
Invoke-Setup startup
$shared=@{}
foreach ($f in 'dinput8.dll','dinput8_Emma.dll','modengine.ini','Emma-data/Emma.exe') { $shared[$f]=Digest "$box/$f" }
Invoke-Setup disable mods
Invoke-Setup startup '' 13
Assert ((Digest "$box/mods/$ai") -eq $original) 'disable'
Invoke-Setup install mods
Invoke-Setup startup
$rows=Invoke-Setup scan
(Get-Item "$box/modCopy/$ai").LastWriteTimeUtc=[DateTime]::UtcNow.AddMinutes(-10)
Invoke-Setup uninstall 'mods modCopy' 1 $SetupPath $rows.token
Assert ((Digest "$box/mods/$ai") -eq $patched) 'accepted stale selection'
Move-Item -LiteralPath "$box/Mod 改名" -Destination "$box/temp/away"
Invoke-Setup uninstall 'mods modCopy otherMOD'
Assert ((Digest "$box/modCopy/$ai") -eq $original -and (Test-Path "$box/mods/player.txt")) 'copy baseline'
foreach ($f in $shared.Keys) { Assert ((Digest "$box/$f") -eq $shared[$f]) "shared file changed $f" }
Invoke-Setup startup '' 13
$rows=Invoke-Setup scan
Assert ($rows.total -eq 1 -and '失联' -in $rows.folder.status) 'lost instance removed'
Invoke-Setup uninstall '"Mod 改名"' 1
Move-Item -LiteralPath "$box/temp/away" -Destination "$box/returned"
Invoke-Setup uninstall returned
Assert ((Digest "$box/returned/$ai") -eq $original -and (Test-Path "$box/returned/player.txt")) 'final restore'
foreach ($f in $shared.Keys+'Emma-data') { Assert (!(Test-Path "$box/$f")) "residue $f" }
# Exercise the actual BI proxy without touching the running installation.
$proxy='D:/game/mod/sekiro-bi-fork/target/release/sekiro_battle_instinct.dll'
if (Test-Path -LiteralPath $proxy) {
    Copy-Item -LiteralPath $proxy -Destination "$box/dinput8.dll"
    Copy-Item 'D:/game/mod/sekiro-bi-fork/third_party/modengine/dinput8_modengine.dll' $box
    Copy-Item 'D:/game/mod/sekiro-bi-fork/third_party/modengine/modengine.ini' $box
    New-Item -ItemType File "$box/BI-Setup.exe" | Out-Null
    $ini=Digest "$box/modengine.ini"
    Invoke-Setup install 'mods otherMOD'
    Invoke-Setup disable mods
    Invoke-Setup uninstall mods
    Invoke-Setup startup '' 13
    Move-Item -LiteralPath "$box/otherMOD" -Destination "$box/temp/retired"
    Invoke-Setup forget otherMOD
    Assert ((Digest "$box/dinput8.dll") -eq (Digest $proxy) -and (Digest "$box/modengine.ini") -eq $ini -and (Test-Path "$box/dinput8_modengine.dll") -and !(Test-Path "$box/dinput8_Emma.dll")) 'changed BI installation'
}
Write-Host 'Emma multi-instance tests passed'
if ([IO.Path]::GetDirectoryName($box) -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath()) -and [IO.Path]::GetFileName($box).StartsWith('Emma multi ')) {
    Remove-Item -LiteralPath $box -Recurse -Force
}
