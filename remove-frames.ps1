$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if(Get-Process sekiro -ErrorAction SilentlyContinue){throw 'Exit Sekiro first'}
$ani='../../mods/chr/c7400.anibnd.dcx'
if(Test-Path -LiteralPath $ani){
 if((Get-FileHash $ani).Hash -ne 'C0FDEA94F73C62BAA0DC2669EC6610CF5FDD497AB1918727CDBEB6289813D6A8'){throw 'Animation mod changed'}
 Remove-Item -LiteralPath $ani
}
Write-Host 'Emma iframe override removed.'

