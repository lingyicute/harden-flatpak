#!/usr/bin/env bash
# 检查 list-overrides.sh 预置的 lockdown 配置是否偏离 lockdown.sh。
# 有真实 flatpak 时再做一次往返验证；REQUIRE_FLATPAK=1 时缺少 flatpak 视为失败。
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# 提取每个 kName=(...) / kName+=(...) 语句（可跨行）；kCommand 不是权限列表。
arrays() {
    awk '
        !open && match($0, /k[A-Za-z0-9_]+\+?=\(/) { $0 = substr($0, RSTART); open = 1; stmt = "" }
        open {
            end = index($0, ")")
            if (!end) { stmt = stmt $0 "\n"; next }
            stmt = stmt substr($0, 1, end); open = 0
            if (stmt !~ /^kCommand=/) print stmt
        }
        END { if (open) exit 1 }
    ' "$1"
}
arrays "$root/lockdown.sh" > "$tmp/lockdown"
arrays "$root/list-overrides.sh" > "$tmp/list"
[ -s "$tmp/lockdown" ] || { echo 'FAIL: 未能从 lockdown.sh 提取数组' >&2; exit 1; }
diff -u --label lockdown.sh --label list-overrides.sh "$tmp/lockdown" "$tmp/list" || {
    echo 'FAIL: list-overrides.sh 的数组与 lockdown.sh 不一致' >&2; exit 1; }
echo '数组一致'

if ! command -v flatpak > /dev/null; then
    [ "${REQUIRE_FLATPAK:-}" != 1 ] || { echo 'FAIL: 未安装 flatpak' >&2; exit 1; }
    echo '未安装 flatpak，跳过往返验证'
    exit 0
fi

# 用真实 flatpak 在临时目录里运行 lockdown.sh（只视作已安装 Flatseal 且无额外清单策略），
# 结果应当被完全折叠：数组之外的拒绝项或授权发生偏移时会有残留。
real=$(command -v flatpak)
mkdir "$tmp/bin"
printf '#!/bin/sh\ncase "$1" in\nlist) printf '\''user\\tcom.github.tchx84.Flatseal/x86_64/stable\\n'\''; exit 0 ;;\ninfo) exit 0 ;;\nesac\nexec "%s" "$@"\n' "$real" > "$tmp/bin/flatpak"
chmod +x "$tmp/bin/flatpak"
export PATH="$tmp/bin:$PATH" FLATPAK_USER_DIR="$tmp/user" FLATPAK_SYSTEM_DIR="$tmp/system" LOCKDOWN_OS_RELEASE="$tmp/os-release"
bash "$root/lockdown.sh" > /dev/null
out=$(bash "$root/list-overrides.sh")
residue=$(grep -v -e '^========== ' -e '^✔ ' -e '^$' <<< "$out" || true)
if [ -n "$residue" ] || [ "$(grep -c '^✔ ' <<< "$out")" != 2 ]; then
    printf '%s\n' "$out" >&2
    echo 'FAIL: lockdown.sh 的实际结果未被完全折叠' >&2
    exit 1
fi

# 系统总线拒绝只写给已安装应用，上面覆盖不到：按同一清单写一个假应用。
eval "$(grep '^kKnownSystemBusNames=' "$root/lockdown.sh")"
# shellcheck disable=SC2154
"$real" override --user "${kKnownSystemBusNames[@]/#/--system-no-talk-name=}" org.example.App
out=$(bash "$root/list-overrides.sh")
grep -q '^✔ lockdown 系统总线拒绝清单完整' <<< "$out" || {
    echo 'FAIL: 系统总线拒绝清单未被折叠' >&2; exit 1; }
echo "往返验证通过（$("$real" --version)）"
