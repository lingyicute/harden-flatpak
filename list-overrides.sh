#!/usr/bin/env bash
set -euo pipefail

# 只读：显示当前用户和系统级的 override 文件，控制字符等转义显示。
# Flatpak 的所有系统安装共用同一个系统级目录。
red='' reset=''
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != dumb ]; then
    red=$'\e[1;31m' reset=$'\e[0m'
fi

# 把 stdin 里的控制字符、C1、双向/零宽等不可见字符和非法 UTF-8 逐字节写成 <XX>。
# 有转义时返回 3。参数 1：连换行和制表符也转义（用于文件名）。
sanitize() {
    od -An -v -tu1 | LC_ALL=C awk -v oneline="${1:-0}" -v on="$red" -v off="$reset" '
        { for (f = 1; f <= NF; f++) b[++n] = $f + 0 }
        function cont(x) { return x >= 128 && x <= 191 }
        END {
            for (i = 1; i <= n; i += len) {
                c = b[i]; len = 1; ok = (c >= 32 && c < 127) || (!oneline && (c == 9 || c == 10))
                if (c >= 194 && c <= 244) {
                    size = c < 224 ? 2 : c < 240 ? 3 : 4
                    cp = c - (size == 2 ? 192 : size == 3 ? 224 : 240)
                    for (j = 1; j < size && cont(b[i+j]); j++) cp = cp * 64 + b[i+j] - 128
                    if (j == size && !(size == 3 && cp < 2048) && !(size == 4 && (cp < 65536 || cp > 1114111)) && !(cp >= 55296 && cp <= 57343)) {
                        len = size
                        ok = !(cp < 160 || cp == 173 || cp == 1564 || cp == 6158 || (cp >= 8203 && cp <= 8207) ||
                               (cp >= 8232 && cp <= 8238) || (cp >= 8288 && cp <= 8303) || cp == 65279 ||
                               (cp >= 65529 && cp <= 65531) || (cp >= 917504 && cp <= 917631))
                    }
                }
                for (j = 0; j < len; j++)
                    if (ok) printf "%c", b[i+j]
                    else { printf "%s<%02X>%s", on, b[i+j], off; hit = 1 }
            }
            exit hit ? 3 : 0
        }'
}
safe() { printf '%s' "$1" | sanitize 1 || [ $? = 3 ]; }

show() {
    local file=$1 text status=0
    [ -r "$file" ] || { echo "错误：无法读取 $(safe "$file")" >&2; exit 1; }
    echo "========== $(safe "$file") =========="
    text=$(sanitize < "$file") || status=$?
    if [ "$status" = 3 ]; then
        echo "${red}⚠ 文件含控制字符、不可见字符或非法 UTF-8，已转义为 <XX>；请人工检查。${reset}"
    elif [ "$status" != 0 ]; then
        exit "$status"
    fi
    printf '%s\n\n' "$text"
}

user_dir="${FLATPAK_USER_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/flatpak}"
system_dir="${FLATPAK_SYSTEM_DIR:-/var/lib/flatpak}"

found=false
for dir in "$user_dir" "$system_dir"; do
    [ ! -d "$dir" ] || [ -x "$dir" ] || { echo "错误：无法读取 $(safe "$dir")" >&2; exit 1; }
    if [ -d "$dir/overrides" ]; then
        # 文件名也可能含换行，用 NUL 分隔；wait 取回 find/sort 的退出状态。
        mapfile -d '' files < <(find -L "$dir/overrides" -maxdepth 1 -type f -print0 | sort -z)
        wait $!
        for file in "${files[@]}"; do
            show "$file"
            found=true
        done
    fi
done

[ "$found" = true ] || echo "没有任何 override。"
