#!/usr/bin/env bash
set -euo pipefail

# 只读：原样显示当前用户和系统级的 override 文件。
# Flatpak 的所有系统安装共用同一个系统级目录。
user_dir="${FLATPAK_USER_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/flatpak}"
system_dir="${FLATPAK_SYSTEM_DIR:-/var/lib/flatpak}"

found=false
for dir in "$user_dir" "$system_dir"; do
    [ ! -d "$dir" ] || [ -x "$dir" ] || { echo "错误：无法读取 $dir" >&2; exit 1; }
    [ -d "$dir/overrides" ] || continue
    files=$(find -L "$dir/overrides" -maxdepth 1 -type f | sort)
    [ -n "$files" ] || continue
    while IFS= read -r file; do
        echo "========== $file =========="
        cat -- "$file"
        echo
        found=true
    done <<< "$files"
done

[ "$found" = true ] || echo "没有任何 override。"
