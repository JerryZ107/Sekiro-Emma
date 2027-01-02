#Requires -Version 7.2
# Verify a real previous release, upgrade, clean install and rollback in two temporary trees.
param([Parameter(Mandatory)][string]$Previous,
      [switch]$AiOnlyChange, [switch]$SheathChange, [switch]$AnimationOnly,
      [string]$SetupPath="$PSScriptRoot/Emma-Setup.exe",
      [string]$Library='D:/game/mod/sekiro-bi-fork/tools.must-gitignore/Yabber 1.3.1/lib/SoulsFormats.dll')
$ErrorActionPreference='Stop'
$repo=(Resolve-Path "$PSScriptRoot/..").Path
$env:PATH="$repo;$env:PATH"
Add-Type -Path $Library
$root=[IO.Directory]::CreateTempSubdirectory('Emma upgrade ').FullName
Write-Host $root
$before="$root/previous.exe"
$new="$root/current.exe"
Copy-Item -LiteralPath $Previous -Destination $before
Copy-Item -LiteralPath $SetupPath -Destination $new
function Invoke-TestInstaller($tool,$dir,$action) {
    $process=Start-Process $tool -ArgumentList "$action ""$dir""" -WorkingDirectory $dir -WindowStyle Hidden -Wait -PassThru -RedirectStandardError "$root/error.txt"
    if ($process.ExitCode) { throw "$action failed: $(Get-Content "$root/error.txt" -Raw)" }
}
function Read-Resources($dir) {
    $hashes=@{}
    foreach ($file in Get-ChildItem "$dir/mods" -File -Recurse -Filter *.dcx) {
        $key=[IO.Path]::GetRelativePath("$dir/mods",$file.FullName)
        $bytes=[IO.File]::ReadAllBytes($file.FullName)
        if ($key.StartsWith('sfx')) { $bytes=[SoulsFormats.DCX]::Decompress($bytes) }
        $hashes[$key]=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
    }
    if ($hashes.Count -ne 6) { throw "Unexpected resource count $($hashes.Count)" }
    return $hashes
}
foreach ($name in 'upgrade','clean') {
    $dir=New-Item -ItemType Directory "$root/$name" | Select-Object -ExpandProperty FullName
    New-Item -ItemType File "$dir/sekiro.exe" | Out-Null
    Copy-Item "$repo/oo2core_6_win64.dll" $dir
    if ($name -eq 'upgrade') {
        Invoke-TestInstaller $before $dir install
        $reference=Read-Resources $dir
    }
    Invoke-TestInstaller $new $dir install
    $actual=Read-Resources $dir
    if (($AiOnlyChange -or $SheathChange -or $AnimationOnly) -and $name -eq 'upgrade') {
        foreach ($key in $reference.Keys) {
            $changed=$reference[$key] -ne $actual[$key]
            if ($changed -ne ((!$AnimationOnly -and $key.StartsWith('script')) -or (($SheathChange -or $AnimationOnly) -and $key.EndsWith('c7400.anibnd.dcx')))) { throw "Unexpected upgrade delta: $key" }
        }
        $reference=$actual
    }
    foreach ($key in $reference.Keys) {
        if ($reference[$key] -ne $actual[$key]) { throw "Different output: $key" }
    }
    if ((Get-FileHash "$dir/Emma-data/Emma.exe").Hash -ne (Get-FileHash $new).Hash) { throw 'Worker mismatch' }
    Invoke-TestInstaller $new $dir uninstall
    foreach ($file in 'mods','Emma-data','dinput8.dll','dinput8_Emma.dll','modengine.ini') {
        if (Test-Path -LiteralPath "$dir/$file") { throw "Residue: $file" }
    }
    Write-Host "$name passed"
}
if ([IO.Path]::GetDirectoryName($root) -eq [IO.Path]::TrimEndingDirectorySeparator([IO.Path]::GetTempPath()) -and
    [IO.Path]::GetFileName($root).StartsWith('Emma upgrade ')) { Remove-Item -LiteralPath $root -Recurse -Force }
