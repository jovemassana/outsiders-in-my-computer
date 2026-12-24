# Reads cases (one JSON object per line) and prints: id, answer, reason. Usage: judge_windows.ps1 CASES
param([string]$Cases)
. "$PSScriptRoot\..\windows.ps1"
foreach ($line in [IO.File]::ReadAllLines((Resolve-Path $Cases))) {
    $c = $line | ConvertFrom-Json
    if ($c.system -ne 'windows') { continue }
    $signed = if ($c.script_signature) { $c.script_signature -eq 'valid' } else { $null }
    $a = Get-Answer ([pscustomobject]@{ Name = $c.name; Command = $c.command; Exists = $c.file_exists; Signature = $c.signature; Maker = $c.signed_by; ScriptSigned = $signed })
    "$($c.id)`t$($a.Mark)`t$($a.Why)"
}
