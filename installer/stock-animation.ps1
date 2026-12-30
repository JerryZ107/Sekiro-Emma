# DS Animation Studio may have reserialized the working copy, including unrelated TAE actions.
function Get-StockAnimation {
    $expected='7B08D97705F6E48FDD6766F1738E8A775B32C8B30B00853FFD23D85439DB0F01'
    foreach ($root in "$PSScriptRoot/..","$PSScriptRoot/../../..") {
        $file="$root/chr/c7400.anibnd.dcx"
        if ((Test-Path -LiteralPath $file) -and (Get-FileHash -LiteralPath $file).Hash -eq $expected) {
            return (Resolve-Path -LiteralPath $file).Path
        }
    }
    throw 'Missing original c7400.anibnd.dcx'
}
