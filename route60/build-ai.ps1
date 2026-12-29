#Requires -Version 7.2
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    # Keep the source path relative for the game's Lua 5.0 bytecode.
    & .\luac.exe -o route60/ai.luac route60/Parry.lua
    if ($LASTEXITCODE) { throw 'AI compilation failed' }
    python route60/splice.py
    if ($LASTEXITCODE) { throw 'AI splice failed' }
    & .\lua.exe route60/test.lua
    if ($LASTEXITCODE) { throw 'AI tests failed' }
    & "$PSScriptRoot/pack.ps1"
} finally {
    Pop-Location
}
