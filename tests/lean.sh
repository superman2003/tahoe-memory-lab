#!/bin/bash
# All persistent-setting tests use an isolated mock or a unique throwaway test domain.
set -eu
set -o pipefail
export LC_ALL=C
base=$(cd -P -- "$(dirname -- "$0")/.." && pwd)
cd "$base"
b=$(mktemp -d 2>/dev/null || mktemp -d -t TahoeLeanTests)
domain="org.tahoememorylab.unittest.$$"
STORE="$b/state"
mkdir "$STORE"
cleanup(){
    if [ "$(uname -s)" = Darwin ];then /usr/bin/defaults delete "$domain" >/dev/null 2>&1 || :;fi
    rm -f -- "$b"/input "$b"/state.pid "$b"/data "$b"/output "$b"/value "$b"/state/TestSetting
    rmdir "$STORE" "$b" 2>/dev/null || :
}
trap cleanup EXIT
. ./lib/settings.sh
printf '8000 32000\r\n' > "$b/input"
[ "$(windows_reference "$b/input")" = 8000 ]
printf '9012 32000\n' > "$b/input"
[ "$(windows_reference "$b/input")" = 9012 ]
printf '36000 32000\n' > "$b/input"
[ -z "$(windows_reference "$b/input")" ]
printf '8000 32000\n3 4\n' > "$b/input"
[ -z "$(windows_reference "$b/input")" ]
printf '8000 32000 private\n' > "$b/input"
[ -z "$(windows_reference "$b/input")" ]
printf '%s\n' 'PASS Windows CRLF, LF and invalid baseline rejection'
if [ "$(uname -s)" != Darwin ];then
    defaults(){
        [ "$2" = "$domain" ] || return 1
        case "$1" in
            read) if [ -f "$b/value" ];then cat "$b/value";else echo 'Key does not exist' >&2;return 1;fi ;;
            read-type) printf 'Type is boolean\n';;
            delete) rm -f "$b/value";;
            write) case "$5" in true) echo 1;;false) echo 0;;*) return 1;;esac >"$b/value";;
            *) return 1;;
        esac
    }
fi
trap 'printf "FAIL preferences at line %s\n" "$LINENO" >&2' ERR
printf 'Initial test preference: %s\n' "$(pref_read "$domain" TestSetting || printf unknown)"
pref desktop "$domain" TestSetting 1 test
printf 'Readback: %s\n' "$(pref_read "$domain" TestSetting || printf unknown)"
if [ "$(uname -s)" = Darwin ];then
    defaults read-type "$domain" TestSetting || :
    defaults read "$domain" TestSetting || :
fi
[ "$(pref_read "$domain" TestSetting)" = 1 ]
[ "$(cat "$STORE/TestSetting")" = absent ]
pref desktop "$domain" TestSetting 1 test
[ "$(cat "$STORE/TestSetting")" = absent ]
pref undo "$domain" TestSetting 1 test
[ "$(pref_read "$domain" TestSetting)" = absent ]
pref_write "$domain" TestSetting 0
pref desktop "$domain" TestSetting 1 test
[ "$(pref_read "$domain" TestSetting)" = 1 ]
pref undo "$domain" TestSetting 1 test
[ "$(pref_read "$domain" TestSetting)" = 0 ]
defaults delete "$domain" TestSetting
pref desktop "$domain" TestSetting 1 test
pref_write "$domain" TestSetting 0
pref undo "$domain" TestSetting 1 test
[ "$(pref_read "$domain" TestSetting)" = 0 ]
printf '%s\n' 'PASS preference apply, repeated apply, restore and user override'
awk -v me=501 -v state="$b/state.pid" -f lib/processes.awk >"$b/output" <<'DATA'
101 501 2048 3.3 /Applications/WeChat.app/Contents/MacOS/WeChat
203 501 2048 1.0 /Applications/QQ.app/Contents/MacOS/QQ
304 501 4096 6.0 /Applications/ChatGPT.app/Contents/MacOS/ChatGPT
401 501 2048 3.0 /Applications/QQ.app/Contents/Frameworks/QQ Helper
1011 502 2048 3.0 /Applications/QQ.app/Contents/MacOS/QQ
DATA
[ "$(cat "$b/state.pid")" = "101 203 304" ]
if grep -E '101|203|304|/Applications' "$b/output" >/dev/null;then exit 1;fi
printf '%s\n' 'PASS primary application continuity and PID redaction'
target(){
    printf '1\t0\t32768\tNORMAL\t0\t512\t512\t1000\t1\t3\t0\t90\t0\t4096\t12000\t10976\n' > "$b/data"
    printf '2\t15\t32768\t%s\t0\t512\t512\t1000\t1\t%s\t0\t90\t0\t4096\t%s\t10976\n' "$1" "$2" "$3" >> "$b/data"
    awk -v stable="$4" -f lib/target.awk "$b/data"
}
target NORMAL 3 12200 yes | grep -F '本次达标' >/dev/null
target NORMAL 3 12200 no | grep -F '不可判定' >/dev/null
target WARN 3 12200 yes | grep -F '仍需复核' >/dev/null
target NORMAL 4 12200 yes | grep -F '仍需复核' >/dev/null
target NORMAL 3 13108 yes | grep -F '本次未达到' >/dev/null
target NORMAL 3 NA yes | grep -F '跳过' >/dev/null
printf '%s\n' 'PASS 40 percent goal, interrupted sessions, pressure, swap and unknown data'
