# Sourced by start.command. User preferences only. No login items, daemons or kexts.
# The backup stores individual booleans, not whole preference domains.
pref_read(){
    local domain="$1" key="$2" t v out
    if ! v=$(defaults read "$domain" "$key" 2>&1);then
        case "$v" in
            *"does not exist"*|*"doesn’t exist"*|*"not found"*|*"不存在"*) printf 'absent';return 0 ;;
            *) return 1;;
        esac
    fi
    t=$(defaults read-type "$domain" "$key" 2>/dev/null) || return 1
    case "$t" in *boolean*|*Boolean*|*BOOL*|*布尔*) ;; *) return 1;;esac
    case "$v" in
        1|YES|true|TRUE) out=1;;
        0|NO|false|FALSE) out=0;;
        *) return 1;;
    esac
    printf '%s' "$out"
}
pref_write(){
    case "$3" in
        1) defaults write "$1" "$2" -bool true ;;
        0) defaults write "$1" "$2" -bool false ;;
        *) return 1 ;;
    esac
}
store_ok(){
    [ -n "$HOME" ] && [ -d "$HOME" ] && [ ! -L "$STORE" ] || return 1
    if [ ! -d "$STORE" ];then mkdir -p "$STORE" || return 1;fi
    [ -O "$STORE" ] && [ ! -L "$STORE" ]
}
pref(){
    local action="$1" domain="$2" key="$3" desired="$4" label="$5"
    local original snapshot current saved actual
    snapshot="$STORE/$key"
    if [ -L "$snapshot" ];then printf '跳过异常的备份路径    %s\n' "$label";return 0;fi
    if [ "$action" = undo ] && [ ! -f "$snapshot" ];then return 0;fi
    current=$(pref_read "$domain" "$key") || { printf '系统不允许读取，已跳过    %s\n' "$label";return 0; }
    if [ "$action" = undo ];then
        saved=$(cat "$snapshot") || return 1
        case "$saved" in 0|1|absent) ;; *) printf '备份无法识别，已跳过    %s\n' "$label";return 1;;esac
        if [ "$current" = "$saved" ];then
            printf '该项已恢复    %s\n' "$label"
        elif [ "$current" != "$desired" ];then
            printf '已由用户或系统改动，保留现值    %s\n' "$label";return 0
        else
            if [ "$saved" = absent ];then
                defaults delete "$domain" "$key" >/dev/null 2>&1 || :
            else
                pref_write "$domain" "$key" "$saved" >/dev/null 2>&1 || :
            fi
            actual=$(pref_read "$domain" "$key") || actual=unknown
            if [ "$actual" != "$saved" ];then
                printf '未能恢复，已保留备份    %s\n' "$label";return 1
            fi
            printf '已恢复    %s\n' "$label"
        fi
        rm -f -- "$snapshot" || return 1
        return 0
    fi
    if [ "$current" = "$desired" ];then printf '已经设置    %s\n' "$label";return 0;fi
    original=$current
    if [ -e "$snapshot" ];then
        [ -f "$snapshot" ] || return 1
        saved=$(cat "$snapshot") || return 1
        if [ "$original" != "$saved" ];then
            printf '检测到后续更改，保持不变    %s\n' "$label";return 0
        fi
    else
        (set -C; printf '%s\n' "$original" >"$snapshot") 2>/dev/null || return 1
    fi
    if ! pref_write "$domain" "$key" "$desired" >/dev/null 2>&1;then
        printf '系统拒绝写入，未计为成功    %s\n' "$label"
        return 0
    fi
    actual=$(pref_read "$domain" "$key") || actual=unknown
    if [ "$actual" = "$desired" ];then
        printf '写入后复核通过    %s\n' "$label"
    else
        printf '未确认写入    %s\n' "$label"
    fi
}
tuning(){
    local action="$1" err=0
    STORE="$HOME/Library/Application Support/TahoeMemoryLab/UserSettings-v1"
    if [ "$action" = undo ] && [ ! -d "$STORE" ];then printf '%s\n' '没有可恢复的偏好备份。';return 0;fi
    store_ok || { printf '%s\n' '无法安全保存原值，未改偏好。';return 1; }
    if [ "$action" = undo ] || [ "$action" = desktop ];then
        pref "$action" com.apple.WindowManager StandardHideWidgets 1 '普通桌面隐藏小组件' || err=1
        pref "$action" com.apple.WindowManager StageManagerHideWidgets 1 '台前调度隐藏桌面小组件' || err=1
        pref "$action" com.apple.universalaccess reduceTransparency 1 '减少透明度' || err=1
        pref "$action" com.apple.universalaccess reduceMotion 1 '减弱动态效果' || err=1
        if [ "$action" != undo ];then
            printf '%s\n' '若系统保护了辅助功能偏好，可在“系统设置 → 辅助功能 → 显示 / 动态效果”中自行选择。'
        fi
    fi
    if [ "$action" = undo ] || [ "$action" = resume ];then
        pref "$action" NSGlobalDomain NSQuitAlwaysKeepsWindows 0 '退出应用时关闭窗口' || err=1
    fi
    printf '%s\n' '部分界面变化要到下次登录才可见。本工具不会重启桌面、切换登录项或注销用户。'
    return "$err"
}
# Accept only the two integer fields produced by WindowsReference.ps1.
# Windows copies may end with CRLF even if read on a Unix volume.
windows_reference(){
    [ -f "$1" ] && [ ! -L "$1" ] || return 0
    awk 'NR==1 {sub(/\r$/, "", $0)
          if(NF==2 && $1~/^[0-9]+$/ && $2~/^[0-9]+$/ &&
             $1>0 && $1+0<=$2+0 && $2+0<16777216) ref=$1}
         END { if(NR==1 && ref!="") print ref }' "$1"
}
