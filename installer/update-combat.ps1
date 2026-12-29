#Requires -Version 7.2
# Update a local test install after the current game session, then read it back.
param(
    [string]$Game = "$PSScriptRoot/../../..",
    [string]$Mod = 'mods',
    [switch]$ExactTimeline
)
$ErrorActionPreference = 'Stop'
$Game = (Resolve-Path -LiteralPath $Game).Path
$setup = Join-Path $PSScriptRoot 'Emma-Setup.exe'
$record = Join-Path $Game 'Emma-data/install.xml'
$buildHash = (Get-FileHash -LiteralPath $setup).Hash
$stateHash = (Get-FileHash -LiteralPath $record).Hash
$running = Get-Process -Name sekiro -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -eq (Join-Path $Game 'sekiro.exe') }
foreach ($process in $running) {
    "Waiting for sekiro.exe (PID $($process.Id)) to exit"
    $process.WaitForExit()
}
if ((Get-FileHash -LiteralPath $setup).Hash -ne $buildHash -or
    (Get-FileHash -LiteralPath $record).Hash -ne $stateHash) {
    throw 'Build or installed version changed while waiting'
}
& $setup install $Game $Mod | Out-String
if ($LASTEXITCODE) { throw "Install failed ($LASTEXITCODE)" }
& $setup check $Game | Out-String
if ($LASTEXITCODE) { throw "Check failed ($LASTEXITCODE)" }
& "$PSScriptRoot/verify-combat.ps1" -Game $Game -Mod $Mod -ExactTimeline:$ExactTimeline
