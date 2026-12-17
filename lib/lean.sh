# This script is sourced from start.command. No resident process or scheduler.
tune_lean(){
    local reply app label yr state code
    printf '\n%s\n' '轻量运行    微信、QQ、ChatGPT 保持运行，网络与登录项不变。'
    printf '%s\n' '1  减少桌面小组件、透明度和动态效果，收起三个后台窗口（可恢复）'
    printf '%s\n' '2  只收起后台窗口，保留当前桌面偏好'
    printf '%s\n' '3  只改变桌面偏好，保持窗口可见'
    printf '%s\n' '0  原样返回，不执行优化'
    printf '选择 [0] '
    IFS= read -r reply || return 1
    case "$reply" in 1|2|3) ;; *) return 1;; esac
    if [ "$reply" = 1 ] || [ "$reply" = 3 ];then
        tuning desktop || printf '%s\n' '部分设置未能保存。'
    fi
    if [ "$reply" = 1 ] || [ "$reply" = 2 ];then
        for app in com.tencent.xinWeChat com.tencent.qq com.openai.codex;do
            case "$app" in
                com.tencent.xinWeChat) label=微信;;
                com.tencent.qq) label=QQ;;
                com.openai.codex) label=ChatGPT;;
            esac
            state=$(apps hide "$app") || state=not-available
            case "$state" in
                hidden) hidden_apps="$hidden_apps $app";printf '%s 已收起，没有退出。\n' "$label";;
                absent) printf '未找到 %s 的唯一普通窗口进程。\n' "$label";;
                *) printf '%s 窗口保持原样。\n' "$label";;
            esac
        done
    fi
    if yes '减少下次重新打开应用时恢复的旧窗口？不改登录项。';then
        tuning resume || printf '%s\n' '未能保存窗口偏好。'
    fi
    if yes '逐项选择是否退出浏览器等其他应用？默认全保留。';then relieve;fi
    printf '%s\n' '选择性缓存回收只适合暂时空闲、压力正常时。它会向整个系统发送一次短暂的模拟内存警告，可能引起标签页或图片重载。'
    printf '%s\n' '不分配内存施压。是否清理缓存由各应用决定。正在通话、投屏、工作或下载时请跳过。'
    if yes '尝试一次 3 秒缓存回收通知？';then
        state=$(sysctl -n kern.memorystatus_vm_pressure_level 2>/dev/null) || state=unknown
        if [ "$state" != 1 ];then
            printf '%s\n' '压力不在正常状态或读数不可用，跳过通知。'
        elif [ ! -x /usr/bin/memory_pressure ];then
            printf '%s\n' '系统没有可用的通知工具，已跳过。'
        else
            code=0
            /usr/bin/memory_pressure -S -l warn -s 3 >/dev/null 2>&1 || code=$?
            if [ "$code" -eq 0 ];then
                printf '%s\n' '模拟通知已结束。只有实际复测结果用于比较。' | tee -a "$work/summary.txt"
            else
                printf '%s\n' '系统没有接受通知，已跳过。不会请求管理员权限。'
            fi
            requested_notice=yes
        fi
    fi
    printf '%s\n' '等待 15 秒让窗口与缓存状态稳定。不要关闭三款常驻应用。'
    sleep 15
    if [ "$requested_notice" = yes ];then
        state=$(sysctl -n kern.memorystatus_vm_pressure_level 2>/dev/null) || state=unknown
        if [ "$state" != 1 ];then
            printf '%s\n' '警告后未确认压力回到正常水平，停止达标判断。'
            stable=no
        fi
    fi
    return 0
}
show_again(){
    local app
    if [ -n "$hidden_apps" ] && yes '是否重新显示刚才收起的窗口？';then
        for app in $hidden_apps;do
            apps unhide "$app" >/dev/null || printf '%s\n' '可在程序坞点按图标恢复窗口。'
        done
    fi
}
