# Is somebody else inside this PC? What starts by itself, what runs on a timer, and who may control it.
# It only reads. It changes nothing, saves nothing and sends nothing.
#   powershell -NoProfile -ExecutionPolicy Bypass -File windows.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File windows.ps1 -All     also lists what is fine
# Three answers: LOOK FIRST, DO YOU KNOW THIS? and fine. None of them is proof of a break-in.
param([switch]$All)
$ErrorActionPreference = 'SilentlyContinue'

# Programs made for controlling a computer from somewhere else. All of them have honest uses, and scammers use them too.
$RemoteTools = 'TeamViewer|AnyDesk|RustDesk|ScreenConnect|ConnectWise|Splashtop|LogMeIn|GoToAssist|GoToMyPC|UltraViewer|Supremo|AeroAdmin|Ammyy|RemotePC|Remote Utilities|rutserv|DWAgent|DWService|MeshAgent|MeshCentral|(?<![a-z])Atera|NinjaRMM|Kaseya|SimpleHelp|Zoho ?Assist|ISL ?Light|NetSupport|client32\.exe|(?<![a-z])Radmin|TightVNC|tvnserver|RealVNC|vncserver|UltraVNC|winvnc|TigerVNC|(?<![a-z])Parsec|NoMachine|Chrome ?Remote ?Desktop|chromoting|remoting_(me2me_)?host|Iperius ?Remote|HopToDesk|Getscreen|FixMe\.?IT|Action1|Level\.io|Pulseway|Teramind|ActivTrak|Hubstaff|Spyrix|FlexiSPY|mSpy|Refog|KidLogger|Veriato|SentryPC|WebWatcher'
$Runners = 'python\w*|pyw?|powershell|pwsh|cmd|wscript|cscript|mshta|rundll32|regsvr32|node|bash|wsl|msiexec|java\w*|conhost|forfiles|installutil|msbuild|autohotkey\w*|autoit\w*|nssm|srvany|winsw\w*'
# Honest programs that open a door: whoever is on the other side can get in, look or listen.
$Doors = 'sshd|ngrok|cloudflared|frpc|chisel|plink|psexesvc|screencapture|jamf\w*|kandji\w*|mosyle\w*|intune\w*|hexnode\w*|addigy\w*|jumpcloud[\w-]*|manageengine\w*|meshagent\w*'
# An e-mail address in a line counts only next to a word for sending or recording: many honest programs name the account they serve.
$Sending = 'smtp|send|sends|sending|reports?|logs?|logger|logfile|keylog\w*|capture\w*|record\w*'
$Address = '[\w.+-]+@[\w-]+\.[a-z]{2,}'
$Watching = '(?i)(^|\W)(hidden|hide|stealth|invisible|silent-?watch|keylog\w*|screenshots?|spy\w*)(\W|$)|--?(upload|report(-?to)?|send-?to|exfil\w*)\b[ =:]|(monitor|watch|track|keylog|spy|surveil)\w*.*https?:|' +
    "(^|[^a-z0-9])($Sending)([^a-z0-9].*)?[^\w.+-]$Address|$Address[\w.-]*[^\w.-](.*[^a-z0-9])?($Sending)([^a-z0-9]|`$)"
$WindowsNames = 'svchost|lsass|csrss|winlogon|services|smss|wininit|explorer|taskhostw|spoolsv|dwm|conhost|runtimebroker|ctfmon|sihost|dllhost|searchindexer|rundll32'

function New-Answer([string]$mark, [string]$why) { [pscustomobject]@{ Mark = $mark; Why = $why } }

function Get-Program([string]$cmd) {
    # The program at the start of a line, also when its path has spaces and no quotes.
    $c = $cmd.Trim()
    if ($c -match '^"+([^"]+)"') { return $Matches[1] }
    if ($c -match '^(.+?\.(exe|com|bat|cmd|ps1|vbs|js|jse|wsf|hta|scr|pif|lnk|sys))(\s|$)') { return $Matches[1] }
    return $c.Split(' ')[0]
}

function Get-ScriptIn([string]$rest) {
    if ($rest -match '(?i)"([^"]+\.(ps1|py|pyw|vbs|vbe|js|jse|mjs|cjs|wsf|bat|cmd|hta|dll|jar|sh|ahk|au3))"') { return $Matches[1] }
    if ($rest -match '(?i)((?:[a-z]:|%\w+%|\\\\)[^"<>|]*?\.(ps1|py|pyw|vbs|vbe|js|jse|mjs|cjs|wsf|bat|cmd|hta|dll|jar|sh|ahk|au3))(?=[\s,"'']|$)') { return $Matches[1] }
}

function Get-Answer($f) {
    # $f: Name, Command, Exists, Signature (valid, none, broken), Maker, ScriptSigned
    $cmd = $f.Command
    $program = Get-Program $cmd
    $base = [IO.Path]::GetFileNameWithoutExtension(($program -replace '[<>|]', '')).ToLower()
    $at = $cmd.IndexOf($program); $rest = if ($at -ge 0) { $cmd.Substring($at + $program.Length) } else { '' }
    $runner = $base -match "^($Runners)[\d.]*$"
    $script = if ($runner) { Get-ScriptIn $rest } else { $null }
    $place = "$program`n$script"

    if ($cmd -match '(?i)\b(powershell|pwsh)\b.*\s[-/]e(c|n[a-z]*)?\s+["'']?[A-Za-z0-9+/=<\[]{6,}|frombase64string') { return New-Answer 'LOOK' 'its command is scrambled, so nobody can read what it does' }
    if ($runner -and $cmd -match '(?i)(https?:|\\\\[\w.-]+\\|downloadstring|invoke-webrequest|\biwr\b|\birm\b|\biex\b|invoke-expression|bitsadmin|certutil)') { return New-Answer 'LOOK' 'it fetches something from elsewhere and runs it' }
    if ($cmd -match '(?i)^\W*(\S*\\)?(certutil|bitsadmin|curl)(\.exe)?\b.*https?:') { return New-Answer 'LOOK' 'it fetches something from the internet' }
    if ($f.Signature -eq 'broken') { return New-Answer 'LOOK' 'the program was changed after its maker signed it' }
    if ($place -match '(?i)\\(temp|tmp|downloads|\$recycle\.bin|perflogs)\\|%te?mp%|\\users\\public\\|%public%') { return New-Answer 'LOOK' 'it starts from a temporary, download or shared folder' }
    if ($program -match '(?i)\.(pdf|docx?|xlsx?|jpe?g|png|txt|zip|mp4)\.\w{2,4}$') { return New-Answer 'LOOK' 'a program dressed up as a document' }
    if ($base -match "^($WindowsNames)$" -and $program -match '\\' -and $program -notmatch '(?i)^("?[a-z]:\\windows|%systemroot%|%windir%|\\systemroot)\\') { return New-Answer 'LOOK' 'it has the name of a Windows program but is not in the Windows folder' }
    if ("$($f.Name) $program $script" -match "(?i)($RemoteTools)") { return New-Answer 'ASK' "$($Matches[1]) lets somebody else see or control this computer. Did you install it?" }
    if ($base -match "^($Doors)$" -or ($base -eq 'ssh' -and $rest -cmatch '\s-\w*[RDLN]\b')) { return New-Answer 'ASK' 'it opens a door: somebody outside can reach or manage this computer. Did you set it up?' }
    if ("$program $rest" -match $Watching) { return New-Answer 'ASK' 'its own start line says that it hides, watches or reports. Do you know who gets that?' }
    if ($program -match '^\\\\[^?.]') { return New-Answer 'ASK' 'it starts from another computer on the network' }
    if ($runner -and $cmd -match '(?i)-w(in|indowstyle)?\s+(h|1)|-windowstyle\s+hidden' -and $f.ScriptSigned -ne $true) { return New-Answer 'ASK' 'it runs a script without showing a window' }
    if ($runner -and $script) {
        if ($script -match '(?i)^([a-z]:\\windows|%systemroot%|%windir%)\\') { return New-Answer 'fine' '' }
        if ($base -match '^(rundll32|regsvr32)$' -and $script -match '(?i)\\program files') { return New-Answer 'fine' '' }
        if ($f.ScriptSigned -ne $true) { return New-Answer 'ASK' "it runs a script that no maker signed: $script" }
        return New-Answer 'fine' ''
    }
    if ($base -match '^(rundll32|regsvr32)$' -and $rest -match '(?i)([a-z]:|%\w+%)\\' -and $rest -notmatch '(?i)["\s]([a-z]:\\(windows|program files)|%(systemroot|windir|programfiles)%)\\') { return New-Answer 'LOOK' 'a Windows program loads an unusual file from your own folders' }
    if ($base -match '^(nssm|srvany|winsw\w*)$' -or ($base -eq 'schtasks' -and $rest -match '(?i)[-/]run')) { return New-Answer 'ASK' 'it only starts something else and hides what' }
    if ($runner -and $rest -match '(?i)(^|\s)[-/](c|k|command)\b' ) { return New-Answer 'ASK' 'it runs a typed command instead of a program' }
    if (-not $f.Exists) { return New-Answer 'ASK' 'its program is gone or hidden from you (often a leftover of something removed)' }
    if ($f.Signature -ne 'valid') { return New-Answer 'ASK' 'no maker has signed it (common for small and home-made programs)' }
    return New-Answer 'fine' ''
}

function Get-OddStart([string]$place, [string]$target, [string]$value) {
    # Places where a home PC normally has nothing. Returns nothing when the value is the usual one.
    if (-not $value.Trim()) { return }
    if ($place -eq 'shell') { if ($value.Trim('", ') -notmatch '(?i)^((%systemroot%|%windir%|[a-z]:\\windows)\\)?explorer(\.exe)?$') { return New-Answer 'LOOK' 'the Windows desktop program was replaced or something was added to it' }; return }
    if ($place -eq 'script') { return New-Answer 'LOOK' 'an old, hidden way to start something when you sign in' }
    if ($place -eq 'load') { return New-Answer 'ASK' 'it starts in a way that today''s programs no longer use. Do you know it?' }
    if ($place -eq 'swap') {
        if ($target -match '(?i)^(sethc|utilman|osk|magnify|narrator|displayswitch|atbroker)\.exe$') { return New-Answer 'LOOK' 'a help button of the sign-in screen opens something else: a way in without a password' }
        return New-Answer 'ASK' 'when you open this program, Windows starts another one instead. Some tools for experts do that'
    }
}

if ($MyInvocation.InvocationName -eq '.') { return }   # the tests load only the part above

# ---------- reading the PC ----------
$Found = New-Object System.Collections.ArrayList
$NotChecked = New-Object System.Collections.ArrayList
$Signatures = @{}
function Hide-Home([string]$s) { if ($env:USERPROFILE) { $s = $s -ireplace [regex]::Escape($env:USERPROFILE), '~' }; if ($env:USERNAME.Length -gt 2) { $s = $s -ireplace "\b$([regex]::Escape($env:USERNAME))\b", '(you)' }; $s }
function Add-Found($group, $name, $detail, $answer, $maker) { [void]$Found.Add([pscustomobject]@{ Group = $group; Name = $name; Detail = $detail; Mark = $answer.Mark; Why = $answer.Why; Maker = $maker }) }
function Test-File([string]$path) { $path -and $path -notmatch '^\\\\[^?.]' -and (Test-Path -LiteralPath $path -PathType Leaf) }   # never contacts another computer
function Get-Signature2([string]$path) {
    if (-not $Signatures.ContainsKey($path)) { $Signatures[$path] = Get-AuthenticodeSignature -LiteralPath $path }
    $Signatures[$path]
}
function Add-Command($group, $name, [string]$cmd) {
    $cmd = [Environment]::ExpandEnvironmentVariables($cmd) -replace '^\\\?\?\\', '' -replace '^\\SystemRoot', $env:SystemRoot -replace '^(?i)system32\\', "$env:SystemRoot\System32\"
    # A path with spaces and no quotes: take the longest start that is a real file.
    $program = $null
    if ($cmd -match '^"+([^"]+)"') { $program = $Matches[1] } else {
        $try = ''
        foreach ($w in $cmd.Split(' ')) { $try = ($try + ' ' + $w).Trim(); foreach ($t in $try, "$try.exe") { if (Test-File $t) { $program = $t } }; if ($program) { break } }
        if ($program) { $cmd = '"' + $program + '"' + $(if ($cmd.Length -gt $try.Length) { $cmd.Substring($try.Length) }) } else { $program = Get-Program $cmd }
    }
    $script = Get-ScriptIn $cmd.Substring([Math]::Min($cmd.Length, $cmd.IndexOf($program) + $program.Length + 1))
    if ($program -notmatch '^\\\\' -and -not (Test-File $program)) { $g = Get-Command $program -CommandType Application | Select-Object -First 1; if ($g) { $program = $g.Source } }
    $exists = [bool](Test-File $program)
    $state = 'none'; $maker = ''
    if ($exists) {
        $s = Get-Signature2 $program
        $state = switch ([string]$s.Status) { 'Valid' { 'valid' } 'HashMismatch' { 'broken' } default { 'none' } }
        if ($s.SignerCertificate.Subject -match 'O="?([^",]+)') { $maker = $Matches[1] }
    }
    $scriptSigned = if (Test-File $script) { (Get-Signature2 $script).Status -eq 'Valid' } else { $null }
    Add-Found $group $name $cmd (Get-Answer ([pscustomobject]@{ Name = $name; Command = $cmd; Exists = $exists; Signature = $state; Maker = $maker; ScriptSigned = $scriptSigned })) $maker
}

Write-Host 'Reading this PC. It takes up to a minute and changes nothing.'
# 1. What starts by itself
foreach ($hive in 'HKCU:', 'HKLM:') { foreach ($k in 'Software\Microsoft\Windows\CurrentVersion\Run', 'Software\Microsoft\Windows\CurrentVersion\RunOnce', 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'Software\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce', 'Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run') {
    $key = Get-Item "$hive\$k"; if ($key) { foreach ($n in $key.GetValueNames()) { if ($key.GetValue($n)) { Add-Command 'starts at sign-in' $n ([string]$key.GetValue($n)) } } } } }
$shell = New-Object -ComObject WScript.Shell
foreach ($d in [Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup')) { foreach ($i in Get-ChildItem -LiteralPath $d -File -Force | Where-Object Name -ne 'desktop.ini') {
    $c = '"' + $i.FullName + '"'; if ($i.Extension -eq '.lnk') { $l = $shell.CreateShortcut($i.FullName); $c = ('"{0}" {1}' -f $l.TargetPath, $l.Arguments).Trim() }
    Add-Command 'starts at sign-in' $i.Name $c } }
$w = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon'
if ($w.Shell -and $w.Shell -ne 'explorer.exe') { Add-Found 'starts at sign-in' 'Windows desktop' $w.Shell (New-Answer 'LOOK' 'the Windows desktop program was replaced') }
if ($w.Userinit -and $w.Userinit.Trim(', ') -ne "$env:SystemRoot\system32\userinit.exe") { Add-Found 'starts at sign-in' 'Windows sign-in' $w.Userinit (New-Answer 'LOOK' 'something was added to the Windows sign-in') }
# Quieter places, most of them for one account only.
$nt = 'Software\Microsoft\Windows NT\CurrentVersion'
foreach ($o in @(
    @('shell', 'Windows desktop', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Policies\System', 'Shell'),
    @('shell', 'Windows desktop', "HKCU:\$nt\Winlogon", 'Shell'), @('shell', 'Windows desktop', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System', 'Shell'),
    @('script', 'sign-in script', 'HKCU:\Environment', 'UserInitMprLogonScript'),
    @('load', 'old start line', "HKCU:\$nt\Windows", 'Load'), @('load', 'old start line', "HKCU:\$nt\Windows", 'Run'))) {
    $v = [string](Get-ItemProperty $o[2]).($o[3]); $x = Get-OddStart $o[0] '' $v; if ($x) { Add-Found 'starts at sign-in' $o[1] $v $x } }
# A program that Windows opens in place of another one.
foreach ($k in "HKLM:\$nt\Image File Execution Options", "HKLM:\Software\WOW6432Node\Microsoft\Windows NT\CurrentVersion\Image File Execution Options") {
    foreach ($i in Get-ChildItem $k) { foreach ($j in @($i) + @(Get-ChildItem $i.PSPath)) { $v = [string](Get-ItemProperty $j.PSPath).Debugger; $x = Get-OddStart 'swap' $i.PSChildName $v; if ($x) { Add-Found 'opens instead' $i.PSChildName $v $x } } } }
foreach ($s in Get-CimInstance Win32_Service | Where-Object { $_.StartMode -eq 'Auto' -and $_.PathName -and $_.PathName -notmatch '(?i)^"?[a-z]:\\windows\\system32\\svchost\.exe' }) { Add-Command 'service' $s.DisplayName $s.PathName }
# 2. What runs on a timer or an event
foreach ($t in Get-ScheduledTask | Where-Object State -ne 'Disabled') { foreach ($a in $t.Actions | Where-Object Execute) { Add-Command 'on a timer' ($t.TaskPath + $t.TaskName) ("$($a.Execute) $($a.Arguments)".Trim()) } }
try { foreach ($c in Get-CimInstance -Namespace root\subscription -ClassName __EventConsumer -ErrorAction Stop | Where-Object Name -ne 'SCM Event Log Consumer') { Add-Found 'on an event' $c.Name ([string]($c.CommandLineTemplate + $c.ScriptText)) (New-Answer 'LOOK' 'a hidden trigger that home computers normally do not have') } }
catch { [void]$NotChecked.Add('hidden event triggers (needs "Run as administrator")') }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { [void]$NotChecked.Add('timers only an administrator may see') }
# 3. Who may control this PC
$installed = foreach ($k in 'HKLM:\Software', 'HKLM:\Software\WOW6432Node', 'HKCU:\Software') { Get-ItemProperty "$k\Microsoft\Windows\CurrentVersion\Uninstall\*" | ForEach-Object DisplayName }
foreach ($n in $installed | Where-Object { $_ -match "(?i)($RemoteTools)" } | Sort-Object -Unique) { Add-Found 'can control this PC' $n 'installed' (New-Answer 'ASK' 'it lets somebody else see or control this computer. Did you install it?') }
foreach ($p in Get-Process | Where-Object { $_.Name -match "(?i)($RemoteTools)" } | Sort-Object Name -Unique) { Add-Found 'can control this PC' $p.Name 'running now' (New-Answer 'ASK' 'a remote-control program is running at this moment. Did you start it?') }
if ((Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server').fDenyTSConnections -eq 0) { Add-Found 'can control this PC' 'Remote Desktop is on' 'Settings, System, Remote Desktop' (New-Answer 'ASK' 'anyone with a password of this PC can open its screen over the network. Off by default') }
if ((Get-Service sshd).Status -eq 'Running') { Add-Found 'can control this PC' 'SSH server is running' 'service sshd' (New-Answer 'ASK' 'anyone with a password or key can type commands here over the network. Off by default') }
foreach ($e in Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Enrollments') { $p = Get-ItemProperty $e.PSPath; if ($p.EnrollmentState -eq 1 -and ($p.DiscoveryServiceFullURL -or $p.UPN)) { Add-Found 'can control this PC' "managed by $($p.ProviderID)" "$($p.DiscoveryServiceFullURL)" (New-Answer 'ASK' 'a company or school can manage this PC. Normal only on a work or school PC') } }
$ds = dsregcmd /status | Out-String
if ($ds -match '(AzureAdJoined|EnterpriseJoined|DomainJoined)\s*:\s*YES') { Add-Found 'can control this PC' 'this PC belongs to an organisation' $Matches[1] (New-Answer 'ASK' 'the organisation can set rules on it. Normal only on a work or school PC') }
if ($ds -match 'WorkplaceJoined\s*:\s*YES') { Add-Found 'can control this PC' 'a work or school account is linked' 'Settings, Accounts, Access work or school' (New-Answer 'ASK' 'fine while you use that account. Unlink it when you do not') }
$admins = Get-LocalGroupMember -SID 'S-1-5-32-544'
foreach ($a in $admins) { $u = Get-LocalUser -SID $a.SID; if ($a.SID -ne [Security.Principal.WindowsIdentity]::GetCurrent().User -and -not ($u -and -not $u.Enabled)) { Add-Found 'can control this PC' "another administrator: $($a.Name)" 'Settings, Accounts, Other users' (New-Answer 'ASK' 'this account can change everything here. Do you know whose it is?') } }
if (-not $admins) { [void]$NotChecked.Add('who else is administrator') }
$ie = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
if ($ie.ProxyEnable -eq 1 -or $ie.AutoConfigURL) { Add-Found 'can read your traffic' 'a proxy is set' "$($ie.ProxyServer) $($ie.AutoConfigURL)" (New-Answer 'ASK' 'your web pages go through another computer first. Normal in some companies and with some ad blockers') }
$hosts = Get-Content "$env:SystemRoot\System32\drivers\etc\hosts" | Where-Object { $_ -match '^\s*[\d:a-f.]+\s+\S' -and $_ -notmatch '^\s*(127\.|0\.0\.0\.0|::1)' -and $_ -notmatch 'docker\.internal' }
if ($hosts) { Add-Found 'can read your traffic' 'some web addresses are redirected' "$(@($hosts).Count) line(s) in the hosts file" (New-Answer 'ASK' 'names of web pages are sent to a chosen computer. Normal for programmers') }

# ---------- telling ----------
function Show-Part($title, $mark, $colour) {
    $rows = @($Found | Where-Object Mark -eq $mark | Sort-Object Group, Name, Detail -Unique)
    Write-Host ''; Write-Host "$title ($($rows.Count))" -ForegroundColor $colour
    foreach ($r in $rows) { Write-Host "  - $(Hide-Home $r.Name)  [$($r.Group)]"; if ($r.Why) { Write-Host "      $(Hide-Home $r.Why)" }; if ($All -and $r.Maker) { Write-Host "      made by $($r.Maker)" }; $d = Hide-Home $r.Detail; if ($d.Length -gt 160) { $d = $d.Substring(0, 160) + '...' }; Write-Host "      $d" -ForegroundColor DarkGray }
}
Show-Part 'LOOK FIRST' 'LOOK' 'Red'
Show-Part 'DO YOU KNOW THIS?' 'ASK' 'Yellow'
$makers = $Found | Where-Object { $_.Mark -eq 'fine' -and $_.Maker -and $_.Maker -notmatch '^Microsoft' } | ForEach-Object Maker | Sort-Object -Unique
if ($makers) { Write-Host ''; Write-Host "WHO MADE THE REST? A signature says who made a program, not that you wanted it." -ForegroundColor Cyan; Write-Host "  $($makers -join ' | ')"; Write-Host '  A name here that means nothing to you? Run again with -All and look for it.' }
if ($All) { Show-Part 'FINE' 'fine' 'Green' } else { Write-Host ''; Write-Host "FINE: $(@($Found | Where-Object Mark -eq 'fine').Count) more (show them with -All)" -ForegroundColor Green }
Write-Host ''
if ($NotChecked.Count) { Write-Host "Not checked: $($NotChecked -join '; ')." }
Write-Host 'Never seen by this check: stolen passwords, browser extensions, drivers, and anything that hides itself from Windows.'
Write-Host 'An item here is a question, not proof. Find out what it is before you remove it.'
