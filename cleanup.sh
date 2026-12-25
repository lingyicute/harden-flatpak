#!/bin/sh
set -eu

app_data_dir="${HOME:?}/.var/app"
# Support relocated app data, but never treat the home directory or an ancestor as its contents.
if [ -d "$app_data_dir" ]; then
    data_root=$(realpath -e -- "$app_data_dir")
    home_root=$(realpath -e -- "$HOME")
    case "$home_root/" in
        "${data_root%/}/"*) echo "错误：应用数据目录指向 HOME 或其上级目录，已停止。" >&2; exit 1 ;;
    esac
fi

# ==========================================
# 1. 运行前状态展示
# ==========================================
echo "========== 运行前状态 =========="
echo ">>> flatpak documents --columns=all"
flatpak documents --columns=all || echo "(无法连接文档门户或当前无桌面会话)"

echo ""
echo ">>> ~/.var/app 目录内容"
ls -laH "$app_data_dir" || echo "目录不存在"

# Portal 授权（通知、位置、麦克风等）既不在 override 里也不在 ~/.var/app 里，
# 而是在 ~/.local/share/flatpak/db/（xdg-permission-store）。本脚本未实施删除，
# 只显示出来，免得"清理完成"让人误以为 portal 授权也没了。
echo ""
echo ">>> flatpak permissions（portal 授权；本脚本不清理）"
flatpak permissions || true
echo "================================="
echo ""


# ==========================================
# 2. 执行清理操作
# ==========================================
echo "正在执行清理操作..."

# 杀掉所有实例并等它们真正退出；还有实例在跑就不删数据（以防它们把数据写回来）
# flatpak ps 只在 .ref 创建满 3 秒后才回收已退出的实例（st_mtime + 3 < now，最长约 4 秒），
# 所以刚启动的实例被杀后仍会被列出一阵子，这里至少要等 5 秒。
stop_instances() {
    killed=""
    tab=$(printf '\t')
    i=0
    while [ "$i" -lt 50 ]; do
        instances=$(LC_ALL=C flatpak ps --columns=instance,child-pid)
        [ -z "$instances" ] && return 0
        while IFS="$tab " read -r inst cpid _; do
            [ -n "$inst" ] || continue
            case " $killed " in
                *" $inst "*) continue ;;
            esac
            # child-pid 为 0 时 bwrap 尚未写完 bwrapinfo.json，flatpak kill 重试 0.4s 后可能未发信号便返回 0
            if flatpak kill "$inst" 2>/dev/null && [ "${cpid:-1}" != 0 ]; then
                killed="$killed $inst"
            fi
        done <<EOF
$instances
EOF
        sleep 0.1
        i=$((i + 1))
    done
    instances=$(LC_ALL=C flatpak ps --columns=instance)
    [ -z "$instances" ] && return 0
    echo "错误：仍有 Flatpak 实例在运行，未删除任何数据" >&2
    exit 1
}

stop_instances
documents_ok=true
if ids=$(LC_ALL=C flatpak documents --columns=id); then
    while IFS= read -r id; do
        # Flatpak 1.17+ 在没有文档时向 stdout 打印这句提示，而不是输出空列表
        case "$id" in ""|"No documents found") continue ;; esac
        flatpak document-unexport --doc-id -- "$id" < /dev/null || documents_ok=false
    done <<EOF
$ids
EOF
else
    documents_ok=false
fi
stop_instances

# -H：~/.var/app 本身是符号链接时也照常清理链接指向的目录
# 先恢复目录 u+rwx 权限，防止应用通过 chmod 000 锁死目录以逃避清理或导致脚本中断
if [ -d "$app_data_dir" ]; then
    find -H "$app_data_dir" -type d ! -perm -u=rwx -exec chmod u+rwx -- {} \;
    find -H "$app_data_dir" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
fi

# 同一登录会话内的运行期应用状态 $XDG_RUNTIME_DIR/app/* 及 $XDG_RUNTIME_DIR/.flatpak/*/{tmp,xdg-run,dev-shm}
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -d "$XDG_RUNTIME_DIR/app" ] && [ ! -L "$XDG_RUNTIME_DIR/app" ]; then
    find -P "$XDG_RUNTIME_DIR/app" -type d ! -perm -u=rwx -exec chmod u+rwx -- {} \;
    find -P "$XDG_RUNTIME_DIR/app" -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
fi
if [ -n "${XDG_RUNTIME_DIR:-}" ] && [ -d "$XDG_RUNTIME_DIR/.flatpak" ] && [ ! -L "$XDG_RUNTIME_DIR/.flatpak" ]; then
    # Only traverse the slots that will be removed, not unrelated instance metadata.
    find -P "$XDG_RUNTIME_DIR/.flatpak" -maxdepth 1 -type d ! -perm -u=rx -exec chmod u+rx -- {} \;
    for app in "$XDG_RUNTIME_DIR/.flatpak"/*; do
        [ -d "$app" ] && [ ! -L "$app" ] || continue
        for slot in tmp xdg-run dev-shm; do
            path="$app/$slot"
            [ -e "$path" ] || [ -L "$path" ] || continue
            [ -w "$app" ] || chmod u+w -- "$app"
            if [ -d "$path" ] && [ ! -L "$path" ]; then
                find -P "$path" -type d ! -perm -u=rwx -exec chmod u+rwx -- {} \;
            fi
            rm -rf -- "$path"
        done
    done
fi

# 以 per-app-dev-shm 运行过的应用，其 /dev/shm 是宿主机上的 /dev/shm/flatpak-$APP_ID-XXXXXX（内存中，应用可写）。
# 只处理属于当前用户的真实目录，不跟随符号链接。CLEANUP_SHM_DIR 仅供测试覆盖。
for shm in "${CLEANUP_SHM_DIR:-/dev/shm}"/flatpak-*.*.*-??????; do
    case "${shm##*-}" in *[!a-zA-Z0-9]*) continue ;; ??????) ;; *) continue ;; esac
    [ -d "$shm" ] && [ ! -L "$shm" ] && [ -O "$shm" ] || continue
    find -P "$shm" -type d ! -perm -u=rwx -exec chmod u+rwx -- {} \;
    rm -rf -- "$shm"
done

if [ "$documents_ok" = true ]; then
    echo "清理完成！"
else
    echo "本地数据已清理，但未能确认所有文档已取消导出。" >&2
fi
echo ""


# ==========================================
# 3. 运行后状态展示
# ==========================================
echo "========== 运行后状态 =========="
echo ">>> flatpak documents --columns=all"
flatpak documents --columns=all || echo "(无法连接文档门户或当前无桌面会话)"

echo ""
echo ">>> ~/.var/app 目录内容"
ls -laH "$app_data_dir" || echo "目录不存在"
echo "================================="
echo ""


# ==========================================
# 4. 等待用户回车退出
# ==========================================
if [ -t 0 ]; then
    printf "按回车键(Enter)退出..."
    read -r _ || true
fi
[ "$documents_ok" = true ]
