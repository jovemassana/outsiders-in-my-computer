# Puts invented values into a pretend registry and looks for the right answers. Writes nothing on this computer.
# The four places below answer from this list; everything else windows.ps1 reads is the real computer, and only its counts are used.
param([switch]$Usual)
$nt = 'Software\Microsoft\Windows NT\CurrentVersion'
$pretend = if ($Usual) { @{ "HKCU:\$nt\Winlogon" = @{ Shell = 'explorer.exe' }; 'HKCU:\Environment' = @{ TEMP = 'x' }; "HKCU:\$nt\Windows" = @{ Load = ''; Run = '' } } } else { @{
    "HKCU:\$nt\Winlogon" = @{ Shell = 'explorer.exe, pretend-shell.exe' }
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System' = @{ Shell = 'pretend-policy.exe' }
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\System' = @{ Shell = 'pretend-wide.exe' }
    'HKCU:\Environment' = @{ UserInitMprLogonScript = 'pretend-script.cmd' }
    "HKCU:\$nt\Windows" = @{ Load = 'pretend-load.exe'; Run = 'pretend-run.exe' } } }
$swaps = if ($Usual) { @{ 'notepad.exe' = '' } } else { @{ 'sethc.exe' = 'pretend-door.exe'; 'taskmgr.exe' = 'pretend-expert.exe'; 'pretend-other.exe' = 'pretend-expert.exe'; 'taskmgr.exe#32' = 'pretend-second.exe' } }   # #32: the list for older programs
function Get-ItemProperty {
    param([Parameter(Position = 0, ValueFromPipeline = $true)]$Path)
    process {
        $p = [string]$Path
        if ($p -like 'pretend:*') { return [pscustomobject]@{ Debugger = $swaps[$p.Substring(8)] } }
        if ($p -match '^HKCU:.*(NT\\CurrentVersion\\(Winlogon|Windows)|\\Environment)$|\\Policies\\System$') { if ($pretend[$p]) { return [pscustomobject]$pretend[$p] } else { return } }
        Microsoft.PowerShell.Management\Get-ItemProperty $p
    }
}
function Get-ChildItem {
    param([Parameter(Position = 0)]$Path, [string]$LiteralPath, [switch]$File, [switch]$Force)
    if ("$Path" -like 'pretend:*') { return }
    if ("$Path" -like '*Image File Execution Options') { $old = "$Path" -like '*WOW6432Node*'; return $swaps.Keys | Where-Object { ($_ -like '*#32') -eq $old } | ForEach-Object { [pscustomobject]@{ PSChildName = $_ -replace '#32'; PSPath = "pretend:$_" } } }
    if ($LiteralPath) { Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath $LiteralPath -File:$File -Force:$Force } else { Microsoft.PowerShell.Management\Get-ChildItem $Path }
}
$out = & "$PSScriptRoot\..\windows.ps1" *>&1 | Out-String -Width 400
$part = ''; $name = ''; $got = @{}
foreach ($line in $out -split "`r?`n") {
    if ($line -match '^LOOK FIRST') { $part = 'LOOK' } elseif ($line -match '^DO YOU KNOW') { $part = 'ASK' } elseif ($line -match '^FINE') { $part = 'fine' }
    foreach ($m in [regex]::Matches($line, 'pretend-(shell|policy|wide|script|load|run|door|expert|second)')) { $got[$m.Value] = $part }
}
$want = [ordered]@{ 'pretend-shell' = 'LOOK'; 'pretend-policy' = 'LOOK'; 'pretend-wide' = 'LOOK'; 'pretend-script' = 'LOOK'; 'pretend-load' = 'ASK'; 'pretend-run' = 'ASK'; 'pretend-door' = 'LOOK'; 'pretend-expert' = 'ASK'; 'pretend-second' = 'ASK' }
if ($out -notmatch '(?m)^FINE') { 'MISS the check did not finish'; exit 9 }
$bad = 0
if ($Usual) { $bad = ([regex]::Matches($out, '\[opens instead\]|sign-in script|old start line|desktop program was replaced or')).Count; "usual values: $bad question(s), wanted 0"; exit $bad }
foreach ($n in $want.Keys) { $ok = $got[$n] -eq $want[$n]; if (-not $ok) { $bad++ }; "$(if ($ok) { 'ok  ' } else { 'MISS' }) $n wanted $($want[$n]), got $($got[$n])" }
$rows = ([regex]::Matches($out, '\[opens instead\]')).Count; if ($rows -ne 4) { $bad++ }; "$(if ($rows -eq 4) { 'ok  ' } else { 'MISS' }) every swap has its own line: $rows, wanted 4"
exit $bad
