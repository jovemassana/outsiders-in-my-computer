#!/bin/bash
# Is somebody else inside this Mac? What starts by itself, what runs on a timer, and who may control it.
# It only reads. It changes nothing, saves nothing and sends nothing. No password needed.
#   bash mac.sh
#   bash mac.sh --all     also lists what is fine
# Three answers: LOOK FIRST, DO YOU KNOW THIS? and fine. None of them is proof of a break-in.
# Written for the bash 3.2 that every Mac has.

# Programs made for controlling a computer from somewhere else. All of them have honest uses, and scammers use them too.
REMOTE_TOOLS='TeamViewer|AnyDesk|RustDesk|ScreenConnect|ConnectWise|Splashtop|LogMeIn|GoToAssist|GoToMyPC|UltraViewer|Supremo|AeroAdmin|Ammyy|RemotePC|Remote Utilities|rutserv|DWAgent|DWService|MeshAgent|MeshCentral|(^|[^a-z])Atera|NinjaRMM|Kaseya|SimpleHelp|Zoho ?Assist|ISL ?Light|NetSupport|client32\.exe|(^|[^a-z])Radmin|TightVNC|tvnserver|RealVNC|vncserver|UltraVNC|winvnc|TigerVNC|(^|[^a-z])Parsec|NoMachine|Chrome ?Remote ?Desktop|chromoting|remoting_(me2me_)?host|Iperius ?Remote|HopToDesk|Getscreen|FixMe\.?IT|Action1|Level\.io|Pulseway|Teramind|ActivTrak|Hubstaff|Spyrix|FlexiSPY|mSpy|Refog|KidLogger|Veriato|SentryPC|WebWatcher'
RUNNERS='^(python[0-9.]*|osascript|sh|bash|zsh|dash|ksh|tcsh|perl|ruby|node|php|java|swift|env|nohup|autohotkey.*)$'
# Honest programs that open a door: whoever is on the other side can get in, look or listen.
WRAPPERS='^(open|nice|caffeinate|arch|xargs|expect)$'
DOORS='^(sshd|ngrok|cloudflared|frpc|chisel|screencapture|jamf.*|kandji.*|mosyle.*|intune.*|hexnode.*|addigy.*|jumpcloud.*|manageengine.*)$'
# An e-mail address in a line counts only next to a word for sending or recording: many honest programs name the account they serve.
SENDING='smtp|send|sends|sending|reports?|logs?|logger|logfile|keylog[[:alnum:]]*|capture[[:alnum:]]*|record[[:alnum:]]*'
ADDRESS='[[:alnum:]._+-]+@[[:alnum:]-]+\.[a-z][a-z]'
WATCHING='(^|[^[:alnum:]])(hidden|hide|stealth|invisible|silent-?watch|keylog[[:alnum:]]*|screenshots?|spy[[:alnum:]]*)([^[:alnum:]]|$)|--?(upload|report(-?to)?|send-?to|exfil[[:alnum:]]*)[ =:]|(monitor|watch|track|keylog|spy|surveil)[[:alnum:]]*.*https?:|(^|[^[:alnum:]])('"$SENDING"')([^[:alnum:]].*)?[^[:alnum:]._+-]'"$ADDRESS"'|'"$ADDRESS"'[[:alnum:]._-]*[^[:alnum:]._-](.*[^[:alnum:]])?('"$SENDING"')([^[:alnum:]]|$)'

MARK=''; WHY=''
answer() { MARK="$1"; WHY="$2"; }

judge() {
  # name, command, exists (yes/no), signature (valid/none/broken), maker, script signed (yes/no/empty)
  local name="$1" cmd="$2" exists="$3" sig="$4" maker="$5" script_signed="$6"
  local program base rest script place re
  shopt -s nocasematch
  # The program at the start: an app path may contain spaces.
  re='^"([^"]+)"(.*)$'
  if [[ $cmd =~ $re ]]; then program="${BASH_REMATCH[1]}"; rest="${BASH_REMATCH[2]}"
  else
    re='^(/.*\.(app|xpc|bundle|framework)/[^ ]*(/[^ /]+( [A-Z(][^ /-][^ /]*)*)?)( .*)?$'
    if [[ $cmd =~ $re ]]; then program="${BASH_REMATCH[1]}"; rest="${cmd#"$program"}"
    else program="${cmd%% *}"; rest="${cmd#"$program"}"; fi
  fi
  base="${program##*/}"; script=''
  local runner=no; [[ $base =~ $RUNNERS ]] && runner=yes
  if [ $runner = yes ]; then
    re='((/|~/|\$HOME/)[^"'"'"'<>|;&]*\.(sh|bash|zsh|command|py|scpt|applescript|js|mjs|rb|pl|php|jar))([ "'"'"';]|$)'
    if [[ $rest =~ $re ]]; then script="${BASH_REMATCH[1]}"
    else re='^ +((/|~/).*)$'; [[ $rest =~ $re ]] && { script="${BASH_REMATCH[1]}"; script="${script%% -*}"; }; fi
  fi
  place="$program
$script"

  re='base64 +(-d|--decode|-D)|b64decode|\|[[:space:]]*(ba|z)?sh([[:space:]]|$).*base64|xxd +-r'
  if [[ $cmd =~ $re ]]; then answer LOOK 'its command is scrambled, so nobody can read what it does'
  elif re='(curl|wget|urlopen|urllib|do shell script).*https?:|/dev/tcp/|(^|[ /])(nc|ncat|socat) '; [[ $cmd =~ $re ]] && { [ $runner = yes ] || [[ $base =~ ^(curl|wget|nc|ncat|socat)$ ]]; }; then answer LOOK 'it fetches something from elsewhere and may run it'
  elif [ "$sig" = broken ]; then answer LOOK 'the program was changed after its maker signed it'
  elif re='(^|
)"?(/private)?(/tmp/|/var/tmp/|/var/folders/|/Users/Shared/|/dev/shm/)|/Downloads/|/\.Trash/'; [[ $place =~ $re ]]; then answer LOOK 'it starts from a temporary, download or shared folder'
  elif re='\.(pdf|docx?|xlsx?|jpe?g|png|txt|zip|mp4)\.(app|sh|command|py)'; [[ $place =~ $re ]]; then answer LOOK 'a program dressed up as a document'
  elif re='^com\.apple\.'; [[ $name =~ $re ]] && { re='^/(System/|usr/(bin|sbin|lib|libexec)/|s?bin/|Library/Apple/|Applications/(Safari|Xcode|iMovie|GarageBand|Pages|Numbers|Keynote)\.app/)'; [[ ! $program =~ $re ]]; } && [[ ! $maker =~ ^(Software\ Signing|Apple\ Mac\ OS\ Application\ Signing)$ ]]; then answer LOOK 'it carries an Apple name but Apple did not make it'
  elif re="($REMOTE_TOOLS)"; [[ "$name $program $script" =~ $re ]]; then what="${BASH_REMATCH[1]}"; answer ASK "${what#[^A-Za-z]} lets somebody else see or control this computer. Did you install it?"
  elif [[ $base =~ $DOORS ]] || { [[ $base = ssh ]] && shopt -u nocasematch && re=' -[a-zA-Z]*[RDLN]( |$)' && [[ $rest =~ $re ]]; }; then answer ASK 'it opens a door: somebody outside can reach, see or manage this computer. Did you set it up?'
  elif shopt -s nocasematch; [[ $base =~ $WRAPPERS ]] && re='/' && [[ $rest =~ $re ]]; then answer ASK 'it only starts something else: look at the end of its line'
  elif [[ "$program $rest" =~ $WATCHING ]]; then answer ASK 'its own start line says that it hides, watches or reports. Do you know who gets that?'
  elif re='(^|/)\.[^/.][^/]*'; [[ $place =~ $re ]]; then answer ASK 'it lives in a hidden folder or file'
  elif [ $runner = yes ] && [ -n "$script" ] && [ "$script_signed" != yes ]; then
    re='^/(System|usr/(lib|libexec|share|sbin|bin))/'
    if [[ $script =~ $re ]]; then answer fine ''; else answer ASK "it runs a script that no maker signed: $script"; fi
  elif [ $runner = yes ] && { re=' -(e|c|lc|ce|x?c|m) '; [[ "$rest " =~ $re ]]; }; then answer ASK 'it runs a typed command instead of a program'
  elif [ "$exists" != yes ]; then answer ASK 'its program is gone or hidden from you (often a leftover of something removed)'
  elif [ "$sig" != valid ]; then answer ASK 'no maker has signed it (common for small and home-made programs)'
  else answer fine ''; fi
  shopt -u nocasematch
}

[ "${BASH_SOURCE[0]}" = "$0" ] || return 0   # the tests load only the part above

# ---------- reading the Mac ----------
[ "$(uname)" = Darwin ] || { echo 'This is the Mac version. On Windows use windows.ps1.'; exit 2; }
SHOW_ALL=no; [ "${1:-}" = --all ] && SHOW_ALL=yes
LOOK=''; ASK=''; FINE=''; MAKERS=''; N_LOOK=0; N_ASK=0; N_FINE=0
ME="$(id -un)"
TILDE='~'
hide_home() {
  local s="${1//$HOME/$TILDE}"
  if [ ${#ME} -gt 2 ]; then printf '%s' "$s" | sed -E "s/(^|[^A-Za-z0-9])$ME([^A-Za-z0-9]|\$)/\\1(you)\\2/g"; else printf '%s' "$s"; fi
}
add() {
  # group, name, detail; uses MARK and WHY
  local line
  line="  - $(hide_home "$2")  [$1]"
  [ -n "$WHY" ] && line="$line
      $(hide_home "$WHY")"
  line="$line
      $(hide_home "$3" | tr '\n' ' ' | cut -c1-160)
"
  case "$MARK" in
    LOOK) LOOK="$LOOK$line"; N_LOOK=$((N_LOOK+1));;
    ASK) ASK="$ASK$line"; N_ASK=$((N_ASK+1));;
    *) FINE="$FINE$line"; N_FINE=$((N_FINE+1)); case "${4:-}" in ''|'Software Signing'|'Apple Mac OS Application Signing') ;; *) MAKERS="$MAKERS$4
";; esac;;
  esac
}
signature_of() {
  # sets SIG and MAKER
  local info; SIG=none; MAKER=''
  info="$(codesign -dv --verbose=2 "$1" 2>&1)" || return
  if ! codesign --verify --ignore-resources "$1" 2>/dev/null; then SIG=broken; return; fi
  codesign --verify --ignore-resources -R='anchor apple generic' "$1" 2>/dev/null || return   # signed, but by nobody Apple knows
  MAKER="$(printf '%s\n' "$info" | sed -n 's/^Authority=//p' | head -1 | sed 's/^Developer ID Application: //')"
  [ -n "$MAKER" ] && SIG=valid
}
read_plist() {
  local plist="$1" group="$2" label program args i a cmd exists script_signed='' script=''
  local pb=/usr/libexec/PlistBuddy
  label="$($pb -c 'Print :Label' "$plist" 2>/dev/null)"; [ -n "$label" ] || label="$(basename "$plist" .plist)"
  program="$($pb -c 'Print :Program' "$plist" 2>/dev/null)"
  args=''; i=0
  while a="$($pb -c "Print :ProgramArguments:$i" "$plist" 2>/dev/null)"; do
    [ $i = 0 ] && [ -z "$program" ] && program="$a"
    [ $i -gt 0 ] && { args="$args $a"; [ -z "$script" ] && [ -f "$a" ] && script="$a"; }
    i=$((i+1))
  done
  [ -n "$program" ] || { answer ASK 'this start file cannot be read'; add "$group" "$label" "$plist"; return; }
  if [ -n "$($pb -c 'Print :StartInterval' "$plist" 2>/dev/null)$($pb -c 'Print :StartCalendarInterval' "$plist" 2>/dev/null)" ]; then group='on a timer'; fi
  case "$program" in /*) ;; *) program="$(command -v "$program" || printf '%s' "$program")";; esac
  exists=no; SIG=none; MAKER=''
  [ -f "$program" ] && { exists=yes; signature_of "$program"; }
  [ -n "$script" ] && codesign --verify -R='anchor apple generic' "$script" 2>/dev/null && script_signed=yes
  cmd="\"$program\"$args"
  judge "$label" "$cmd" "$exists" "$SIG" "$MAKER" "$script_signed"
  add "$group" "$label" "$cmd${MAKER:+  (made by $MAKER)}" "$MAKER"
}

echo 'Reading this Mac. It takes up to a minute and changes nothing.'
# 1 and 2. What starts by itself and what runs on a timer
for d in "$HOME/Library/LaunchAgents" /Library/LaunchAgents /Library/LaunchDaemons; do
  for f in "$d"/*.plist; do [ -e "$f" ] && read_plist "$f" 'starts by itself'; done
done
while IFS= read -r line; do
  case "$line" in ''|\#*|[A-Z]*=*) continue;; esac
  answer ASK 'a timer line. Did you write it?'; re='https?:|base64|/tmp/|/dev/tcp/'; [[ $line =~ $re ]] && answer LOOK 'a timer line that fetches, hides or runs from a temporary folder'
  add 'on a timer' 'crontab' "$line"
done <<EOT
$(crontab -l 2>/dev/null)
EOT
hook="$(defaults read com.apple.loginwindow LoginHook 2>/dev/null; defaults read /Library/Preferences/com.apple.loginwindow LoginHook 2>/dev/null)"; [ -n "$hook" ] && { answer LOOK 'an old, hidden way to start something at sign-in'; add 'starts by itself' 'login hook' "$hook"; }
# 3. Who may control this Mac
for a in /Applications/*.app "$HOME"/Applications/*.app; do
  re="($REMOTE_TOOLS)"; shopt -s nocasematch
  if [ -e "$a" ] && [[ $(basename "$a") =~ $re ]]; then answer ASK 'it lets somebody else see or control this computer. Did you install it?'; add 'can control this Mac' "$(basename "$a")" "$a"; fi
  shopt -u nocasematch
done
running="$(ps -axo comm= 2>/dev/null | grep -Ei "$REMOTE_TOOLS" | sed 's|.*/||' | sort -u | tr '\n' ' ')"
[ -n "$running" ] && { answer ASK 'a remote-control program is running at this moment. Did you start it?'; add 'can control this Mac' "$running" 'running now'; }
listening="$(netstat -an 2>/dev/null | grep LISTEN | grep -Ev '(127\.0\.0\.1|::1)\.[0-9]+ ')"
printf '%s\n' "$listening" | grep -Eq '[.:]5900 ' && { answer ASK 'somebody with a password can open this screen over the network. Off by default'; add 'can control this Mac' 'Screen Sharing is on' 'System Settings, General, Sharing'; }
printf '%s\n' "$listening" | grep -Eq '[.:]22 ' && { answer ASK 'somebody with a password or key can type commands here over the network. Off by default'; add 'can control this Mac' 'Remote Login is on' 'System Settings, General, Sharing'; }
managed="$(profiles status -type enrollment 2>/dev/null)"
printf '%s\n' "$managed" | grep -q 'MDM enrollment: Yes' && { answer ASK 'a company or school can manage this Mac. Normal only on a work or school Mac'; add 'can control this Mac' 'managed by an organisation' 'System Settings, General, Device Management (older: Privacy & Security, Profiles)'; }
own="$(profiles list 2>/dev/null | grep -c 'profileIdentifier')"
[ "${own:-0}" -gt 0 ] && { answer ASK 'a profile can change settings such as mail, network or certificates. Do you know who gave it to you?'; add 'can control this Mac' "$own control profile(s)" 'System Settings, General, Device Management (older: Privacy & Security, Profiles)'; }
for u in $(dscl . -read /Groups/admin GroupMembership 2>/dev/null | cut -d: -f2); do
  case "$u" in root|"$ME"|_*) ;; *) answer ASK 'this account can change everything here. Do you know whose it is?'; add 'can control this Mac' "another administrator: $u" 'System Settings, Users & Groups';; esac
done
scutil --proxy 2>/dev/null | grep -Eq '(HTTPEnable|HTTPSEnable|SOCKSEnable|ProxyAutoConfigEnable) : 1' && { answer ASK 'your web pages go through another computer first. Normal in some companies'; add 'can read your traffic' 'a proxy is set' 'System Settings, Network, Details, Proxies'; }
n="$(grep -Ev '^[[:space:]]*(#|$)|^(127\.|255\.|::1|0\.0\.0\.0|fe80)' /etc/hosts 2>/dev/null | wc -l | tr -d ' ')"
[ "${n:-0}" -gt 0 ] && { answer ASK 'names of web pages are sent to a chosen computer. Normal for programmers'; add 'can read your traffic' 'some web addresses are redirected' "$n line(s) in /etc/hosts"; }

# ---------- telling ----------
printf '\nLOOK FIRST (%s)\n%s' "$N_LOOK" "$LOOK"
printf '\nDO YOU KNOW THIS? (%s)\n%s' "$N_ASK" "$ASK"
if [ -n "$MAKERS" ]; then
  printf '\nWHO MADE THE REST? A signature says who made a program, not that you wanted it.\n'
  printf '%s' "$MAKERS" | sort -u | sed 's/^/  - /'
  echo '  A name here that means nothing to you? Run again with --all and look for it.'
fi
if [ $SHOW_ALL = yes ]; then printf '\nFINE (%s)\n%s' "$N_FINE" "$FINE"; else printf '\nFINE: %s more (show them with --all)\n' "$N_FINE"; fi
cat <<'EOT'

Not checked: apps that open at sign-in, helpers inside apps, profiles for the whole Mac, sign-in hooks only an administrator may read.
Look yourself: System Settings, General, Login Items & Extensions. Then General, Device Management. Then System Settings, Privacy & Security, Screen Recording and Accessibility: which apps may see or press things for you.
Never seen by this check: stolen passwords, browser extensions, and anything that hides itself from macOS.
An item here is a question, not proof. Find out what it is before you remove it.
EOT
