#!/usr/bin/env bash
set -euo pipefail

# 只读：显示当前用户和系统级的 override 文件，折叠用户级文件里完整的 lockdown 配置。
# Flatpak 的所有系统安装共用同一个系统级目录。
# --all：不折叠。控制字符等始终转义显示。

# ---- 以下数组须与 lockdown.sh 逐字一致，由 tests/check-drift.sh 检查 ----
kSharePermissions=("network" "ipc")
kSocketPermissions=("wayland" "inherit-wayland-socket" "gpg-agent" "cups" "pcsc" "ssh-auth" "system-bus" "session-bus" "pulseaudio" "x11" "fallback-x11")
kDevicePermissions=("all" "shm" "kvm" "input" "usb" "dri")
kFeaturePermissions=("per-app-dev-shm" "canbus" "bluetooth" "multiarch" "devel")
kFilesystemPermissions=("host:reset" "home" "host-etc" "host" "host-os")
kDangerousFilesystemPermissions=("xdg-data/flatpak/overrides" "~/.config/fish" "~/.config/autostart" "~/.config/systemd" "~/.config/environment.d" "~/.local/share/dbus-1/services" "~/.local/share/systemd" "~/.local/bin" "~/.ssh" "~/.gnupg" "~/.password-store" "xdg-run/gnupg" "xdg-download" "xdg-run/gvfs" "xdg-run/gvfsd" "~/.local/share/flatpak/overrides" "/var/lib/flatpak" "~/.config/gnupg" "xdg-run/docker" "xdg-run/podman" "xdg-run/containers" "xdg-run/libvirt" "xdg-run/keyring" "xdg-run/dconf" "xdg-run/at-spi" "xdg-run/hypr" "xdg-config/fish" "xdg-config/autostart" "xdg-config/systemd" "xdg-config/environment.d" "xdg-data/dbus-1/services" "xdg-data/systemd" "~/.local/share/applications" "xdg-data/applications" "xdg-config/gnupg" "~/.local/share/flatpak" "xdg-data/flatpak" "~/.local/share/keyrings" "xdg-data/keyrings" "~/.local/share/kwalletd" "xdg-data/kwalletd" "~/.bashrc.d" "~/.config/autostart-scripts" "xdg-config/autostart-scripts" "~/.config/plasma-workspace" "xdg-config/plasma-workspace" "~/.config/hypr" "xdg-config/hypr" "~/.config/sway" "xdg-config/sway" "~/.config/i3" "xdg-config/i3" "~/.local/share/gnome-shell" "xdg-data/gnome-shell" "~/.local/share/nautilus-python" "xdg-data/nautilus-python" "~/.pki" "~/.config/git" "xdg-config/git" "~/.aws" "~/.kube" "~/.docker" "~/.config/containers" "xdg-config/containers" "xdg-run/systemd" "xdg-run/dbus-1" "xdg-run/pulse" "xdg-run/gcr" "xdg-run/p11-kit" "xdg-run/speech-dispatcher" "~/.local/share/nautilus/scripts" "xdg-data/nautilus/scripts" "~/.local/share/nemo/scripts" "xdg-data/nemo/scripts" "~/.local/share/nemo/actions" "xdg-data/nemo/actions" "~/.local/share/nemo-python" "xdg-data/nemo-python" "~/.local/share/caja/scripts" "xdg-data/caja/scripts" "~/.local/share/caja-python" "xdg-data/caja-python" "~/.local/share/kio/servicemenus" "xdg-data/kio/servicemenus" "~/.local/share/kwin" "xdg-data/kwin" "~/.local/share/plasma" "xdg-data/plasma" "~/.config/zsh" "xdg-config/zsh" "~/.config/uwsm" "xdg-config/uwsm" "~/.config/gh" "xdg-config/gh" "~/.config/glab-cli" "xdg-config/glab-cli" "~/.config/rclone" "xdg-config/rclone" "~/.config/gopass" "xdg-config/gopass" "~/.local/share/gopass" "xdg-data/gopass" "~/.config/age" "xdg-config/age" "~/.config/sops" "xdg-config/sops" "~/.config/gcloud" "xdg-config/gcloud" "~/.azure" "~/.cargo" "~/.vscode" "~/.config/Code" "xdg-config/Code" "~/.config/VSCodium" "xdg-config/VSCodium" "~/.npm" "~/.yarn" "~/.local/share/pnpm" "xdg-data/pnpm" "~/.m2" "~/.gradle" "~/.config/pip" "xdg-config/pip" "~/.mozilla" "~/.config/google-chrome" "xdg-config/google-chrome" "~/.config/chromium" "xdg-config/chromium" "~/.config/BraveSoftware" "xdg-config/BraveSoftware")
kKnownSessionBusNames=("org.xfce.ScreenSaver" "org.mate.ScreenSaver" "org.cinnamon.ScreenSaver" "org.gnome.ScreenSaver" "org.kde.kwalletd6" "org.gnome.Mutter.IdleMonitor.*" "org.gnome.ControlCenter" "org.gnome.Settings" "org.gnome.SettingsDaemon.MediaKeys" "org.gnome.SessionManager" "org.gnome.Shell.Screenshot" "org.kde.kiod5" "org.kde.kwin.Screenshot" "org.kde.JobViewServer" "org.gtk.vfs.*" "org.freedesktop.secrets" "org.kde.kconfig.notify" "org.kde.kpasswdserver" "org.kde.*" "org.kde.StatusNotifierWatcher" "org.kde.kded6" "org.kde.kpasswdserver6" "org.kde.kiod6" "com.canonical.Unity" "org.freedesktop.Notifications" "org.freedesktop.FileManager1" "org.freedesktop.impl.portal.PermissionStore" "org.freedesktop.impl.portal.*" "org.freedesktop.impl.portal.Secret" "org.freedesktop.impl.portal.desktop.gnome" "org.freedesktop.impl.portal.desktop.gtk" "org.freedesktop.impl.portal.desktop.kde" "org.freedesktop.impl.portal.desktop.wlr" "org.freedesktop.impl.portal.desktop.hyprland" "org.freedesktop.impl.portal.desktop.cosmic" "org.freedesktop.impl.portal.desktop.lxqt" "org.freedesktop.impl.portal.desktop.xapp" "org.freedesktop.impl.portal.desktop.pantheon" "org.freedesktop.systemd1" "org.freedesktop.systemd1.*" "org.freedesktop.Flatpak.*" "org.freedesktop.Flatpak.Development" "org.freedesktop.Flatpak" "com.canonical.AppMenu.Registrar" "org.kde.KGlobalSettings" "org.kde.kded5" "com.canonical.Unity.LauncherEntry" "org.kde.kwalletd5" "org.gnome.SettingsDaemon" "org.a11y.Bus" "com.canonical.indicator.application" "org.freedesktop.ScreenSaver" "ca.desrt.dconf" "org.freedesktop.PowerManagement" "org.gnome.Software" "org.freedesktop.Tracker3.Writeback" "io.missioncenter.MissionCenter.Gatherer" "org.gnome.Shell" "org.gnome.Shell.Extensions" "org.gnome.Shell.Screencast" "org.gnome.Mutter.ScreenCast" "org.gnome.Mutter.DisplayConfig" "org.gnome.keyring" "org.gnome.keyring.SystemPrompter" "org.gnome.OnlineAccounts" "org.gnome.Nautilus" "org.gtk.vfs" "org.gtk.MountOperationHandler" "org.kde.KWin" "org.kde.kwin.Scripting" "org.kde.kwalletd" "org.kde.plasmashell" "org.kde.klipper" "org.kde.kglobalaccel" "org.kde.klauncher5" "org.kde.kdeconnect" "org.kde.baloo" "org.xfce.FileManager" "org.xfce.SessionManager" "org.mate.SessionManager" "org.freedesktop.PackageKit" "org.freedesktop.login1" "org.freedesktop.Accounts" "org.freedesktop.IBus" "org.freedesktop.Tracker3.Miner.Files" "org.freedesktop.Tracker3.Miner.Files.Control" "org.freedesktop.Tracker3.Endpoint" "org.keepassxc.KeePassXC.BrowserServer" "org.freedesktop.impl.portal.desktop.darkman" "org.freedesktop.impl.portal.desktop.dde" "org.freedesktop.impl.portal.desktop.shana" "org.freedesktop.impl.portal.desktop.termfilechooser" "org.bluez.obex" "org.gnome.Sysprof3" "org.gnome.Shell.*" "org.kde.KWin.*" "org.a11y.*" "org.a11y.bus" "org.freedesktop.IBus.*" "org.freedesktop.NativeMessagingProxy" "org.ayatana.indicator.application" "com.system76.CosmicSettingsDaemon" "com.system76.CosmicSettingsDaemon.*" "org.freedesktop.Tracker1" "org.gnome.Mutter.IdleMonitor" "org.freedesktop.Flatpak.SystemHelper" "org.gnome.evolution.dataserver.AddressBook9" "org.gnome.evolution.dataserver.AddressBook10" "org.gnome.evolution.dataserver.Calendar7" "org.gnome.evolution.dataserver.Calendar8" "org.gnome.evolution.dataserver.Sources5" "org.freedesktop.Akonadi" "org.gnome.SettingsDaemon.Color" "org.gnome.SettingsDaemon.Power" "org.gnome.SettingsDaemon.Housekeeping" "org.freedesktop.Telepathy.AccountManager" "org.freedesktop.Telepathy.MissionControl5" "org.freedesktop.UPower" "org.freedesktop.NetworkManager" "org.freedesktop.Avahi" "org.freedesktop.StatusNotifierWatcher" "org.freedesktop.StatusNotifierItem" "org.kde.StatusNotifierItem" "com.canonical.AppIndicator" "com.canonical.dbusmenu" "com.canonical.Unity.Launcher" "com.canonical.Unity.Session" "org.freedesktop.thumbnails.Thumbnailer1" "org.freedesktop.ReserveDevice1.*" "org.freedesktop.PowerManagement.Inhibit" "org.freedesktop.FileManager1.*" "org.freedesktop.Akonadi.*" "org.freedesktop.Telepathy.ChannelDispatcher" "org.gnome.Notifications" "org.gtk.Notifications" "org.gnome.SessionManager.Presence" "org.gnome.evolution.dataserver.*" "org.gnome.GConf" "org.mate.SettingsDaemon" "org.kde.kuiserver" "org.kde.knotify" "org.kde.ScreenSaver" "org.kde.Solid.PowerManagement" "org.kde.kdeconnectd" "org.kde.Shutdown" "org.kde.LogoutPrompt" "org.kde.kssld5" "org.kde.kssld6" "org.kde.kcookiejar5" "org.kde.KWin.NightLight" "org.kde.keyboard" "org.kde.pim.*" "org.mpris.MediaPlayer2.*" "org.gnome.evolution.dataserver.Subprocess.Backend.*" "com.canonical.AppMenu.Registrar.*" "com.feralinteractive.GameMode" "org.unifiedpush.Distributor.*" "org.gnome.Settings.*" "org.gnome.SettingsDaemon.*" "org.gnome.SessionManager.*" "org.gnome.ControlCenter.*" "org.gnome.keyring.*" "org.gnome.OnlineAccounts.*" "org.freedesktop.Tracker3.*" "org.kde.plasmashell.*" "org.kde.kdeconnect.*" "org.freedesktop.impl.portal.desktop.xfce" "org.gnome.Mutter.RemoteDesktop" "org.gnome.Mutter.*" "org.gnome.Shell.Introspect" "org.freedesktop.secrets.*" "org.freedesktop.PackageKit.*" "org.fcitx.Fcitx" "org.fcitx.Fcitx.*" "org.fcitx.Fcitx5" "org.fcitx.Fcitx5.*")
kKnownSystemBusNames=("org.bluez" "org.freedesktop.home1" "org.freedesktop.hostname1" "org.freedesktop.import1" "org.freedesktop.locale1" "org.freedesktop.LogControl1" "org.freedesktop.machine1" "org.freedesktop.network1" "org.freedesktop.oom1" "org.freedesktop.portable1" "org.freedesktop.resolve1" "org.freedesktop.sysupdate1" "org.freedesktop.timesync1" "org.freedesktop.timedate1" "org.freedesktop.systemd1" "org.freedesktop.Avahi" "org.freedesktop.Avahi.*" "org.freedesktop.login1" "org.freedesktop.NetworkManager" "org.freedesktop.UPower" "org.freedesktop.UDisks2" "org.freedesktop.fwupd" "org.freedesktop.Flatpak" "org.freedesktop.Flatpak.*" "org.freedesktop.Flatpak.SystemHelper" "org.freedesktop.systemd1.*" "org.freedesktop.Accounts" "org.freedesktop.PolicyKit1" "org.freedesktop.RealtimeKit1" "org.freedesktop.ModemManager1" "org.freedesktop.GeoClue2" "org.freedesktop.ColorManager" "org.freedesktop.ConsoleKit" "org.freedesktop.FileManager1" "org.freedesktop.Flatpak.Development" "org.fedoraproject.FirewallD1" "org.fedoraproject.FirewallD1.config" "net.reactivated.Fprint" "org.freedesktop.ratbag1" "org.bluez.*" "org.freedesktop.NetworkManager.*" "org.freedesktop.ModemManager1.*" "org.freedesktop.UPower.*" "org.freedesktop.UDisks2.*" "org.freedesktop.Udisks2" "org.freedesktop.GeoClue2.*" "net.hadess.SwitcherooControl" "com.redhat.tuned" "net.openvpn.v3.configuration" "net.openvpn.v3.log" "net.openvpn.v3.sessions" "org.bluez.obex" "org.gnome.Sysprof3" "org.freedesktop.Accounts.*" "org.freedesktop.PolicyKit1.*" "org.freedesktop.login1.*" "org.freedesktop.hostname1.*" "org.freedesktop.timedate1.*" "org.freedesktop.resolve1.*" "org.freedesktop.network1.*" "org.freedesktop.machine1.*" "org.freedesktop.home1.*" "org.freedesktop.import1.*" "org.freedesktop.portable1.*" "org.freedesktop.sysupdate1.*" "org.freedesktop.fwupd.*" "org.fedoraproject.FirewallD1.*" "org.freedesktop.bolt" "org.freedesktop.PackageKit" "org.freedesktop.PackageKit.*" "net.hadess.PowerProfiles" "net.hadess.PowerProfiles.*" "org.freedesktop.UPower.PowerProfiles" "org.freedesktop.UPower.PowerProfiles.*" "net.hadess.SensorProxy" "net.hadess.SensorProxy.*" "org.freedesktop.bolt.*" "org.freedesktop.ColorManager.*" "org.freedesktop.RealtimeKit1.*" "org.freedesktop.locale1.*" "org.freedesktop.timesync1.*" "org.freedesktop.oom1.*" "org.freedesktop.LogControl1.*")
kSubsystemPolicies=("Tracker3.dbus:org.freedesktop.Tracker3.Miner.Files=tracker:Audio" "Tracker3.dbus:org.freedesktop.Tracker3.Miner.Files=tracker:Pictures" "Tracker3.dbus:org.freedesktop.Tracker3.Miner.Files=tracker:Software")
kFlatsealSocketAccess=("wayland")
kFlatsealFilesystemAccess=("/var/lib/flatpak/app:ro" "xdg-data/flatpak/app:ro" "xdg-data/flatpak/overrides:create")
kFlatsealNameAccess=("org.freedesktop.impl.portal.PermissionStore")
kFilesystemPermissions+=("host-root")
# ------------------------------------------------------------------------

fold=true
case "${1:-}" in
    '') ;;
    -a|--all) fold=false ;;
    *) echo "用法：bash list-overrides.sh [--all]" >&2; exit 2 ;;
esac

bold='' green='' yellow='' red='' reset=''
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${TERM:-}" != dumb ]; then
    bold=$'\e[1m' green=$'\e[32m' yellow=$'\e[33m' red=$'\e[1;31m' reset=$'\e[0m'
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

# 期望条目，每行：分组 TAB 节 TAB 键 TAB 值
expect() { local g=$1 s=$2 k=$3 v; shift 3; for v; do printf '%s\t%s\t%s\t%s\n' "$g" "$s" "$k" "$v"; done; }
expected() {
    local p rest
    if [ "$1" = global ]; then
        expect global Context shared "${kSharePermissions[@]/#/!}"
        expect global Context sockets "${kSocketPermissions[@]/#/!}"
        expect global Context devices "${kDevicePermissions[@]/#/!}"
        expect global Context features "${kFeaturePermissions[@]/#/!}"
        expect global Context filesystems "${kFilesystemPermissions[@]/#/!}" "${kDangerousFilesystemPermissions[@]/#/!}"
        for p in "${kKnownSessionBusNames[@]}"; do expect global 'Session Bus Policy' "$p" none; done
        for p in "${kSubsystemPolicies[@]}"; do
            rest=${p#*.}
            expect global "Policy ${p%%.*}" "${rest%%=*}" "!${rest#*=}"
        done
        expect global 'USB Devices' hidden-devices all
        return
    fi
    if [ "$1" = com.github.tchx84.Flatseal ]; then
        expect flatseal Context sockets "${kFlatsealSocketAccess[@]}"
        expect flatseal Context filesystems "${kFlatsealFilesystemAccess[@]}"
        for p in "${kFlatsealNameAccess[@]}"; do expect flatseal 'Session Bus Policy' "$p" talk; done
    fi
    for p in "${kKnownSystemBusNames[@]}"; do expect sysbus 'System Bus Policy' "$p" none; done
}

# 参数：期望条目、override 文件（不含需转义的字节）。只去掉完整分组里的条目，其余原样输出。
# 没有完整分组时返回 5；有完整分组但写法不规范或同一权限另有设置时返回 4；
# 默认拒绝基线只缺 host-root 时返回 6（flatpak 1.16 不支持它，参数 3 为 1 时不要求）。
# secureblue 的 ujust harden-flatpak 把 !host-os 换成 host-os:ro：基线仍可折叠，该授权保留显示。
fold_file() {
    LC_ALL=C awk -F '\t' -v on="$green" -v off="$reset" -v old="${3:-0}" -v sb="$secureblue" '
        function base(v) {
            sub(/^!/, "", v)
            if (v ~ /^if:/) { split(v, part, ":"); v = part[2] }
            sub(/:(ro|rw|create)$/, "", v)
            return v
        }
        NR == FNR {
            id = $2 SUBSEP $3 SUBSEP $4
            if (!(id in group)) { group[id] = $1; total[$1]++ }
            bases[$2, $3, base($4)] = $4; keys[$2, $3] = 1
            next
        }
        { line[++n] = $0 }
        /^$/ || /^#/ { next }
        /^\[[^][]+\]$/ { sec = substr($0, 2, length($0) - 2); if (seen[sec]++) bad = 1; next }
        {
            eq = index($0, "="); key = substr($0, 1, eq - 1); val = substr($0, eq + 1)
            if (sec == "" || eq < 2 || key ~ /^[ \t]|[ \t]$/ || val ~ /^[ \t]|[ \t]$/ || dup[sec, key]++) { bad = 1; next }
            s[n] = sec; k[n] = key
            if (!((sec, key) in keys)) next
            if (index(val, "\\")) bad = 1
            if (sec ~ / Bus Policy$/) { count = 1; v[1] = val }
            else count = split(val, v, ";")
            for (i = 1; i <= count; i++) {
                if (v[i] == "") continue
                if ((sec, key, v[i]) in group) { if (!found[sec, key, v[i]]++) have[group[sec, key, v[i]]]++ }
                else if (sb && sec == "Context" && key == "filesystems" && v[i] == "host-os:ro" && ("global" in total)) hostos = 1
                else if ((sec, key, base(v[i])) in bases) bad = 1
            }
        }
        END {
            if (hostos) total["global"]--
            root = "Context" SUBSEP "filesystems" SUBSEP "!host-root"
            if (("global" in total) && !found[root]) {
                if (old) total["global"]--
                else if (have["global"] == total["global"] - 1) exit 6
            }
            for (g in total) if (total[g] && have[g] == total[g]) complete = 1
            if (!complete) exit 5
            if (bad) exit 4
            name["global"] = "lockdown 默认拒绝基线"
            name["flatseal"] = "lockdown 授予 Flatseal 的访问（wayland、flatpak 目录、PermissionStore）"
            name["sysbus"] = "lockdown 系统总线拒绝清单"
            if (hostos) name["global"] = name["global"] "（secureblue 放开的 host-os:ro 除外）"
            split("global flatseal sysbus", order, " ")
            for (i = 1; i <= 3; i++) {
                g = order[i]
                if (total[g] && have[g] == total[g]) { printf "%s✔ %s完整，已折叠 %d 项（--all 展开）%s\n", on, name[g], total[g], off; full[g] = 1 }
            }
            for (r = 1; r <= n; r++) {
                if (line[r] == "") continue
                if (line[r] ~ /^\[/) { header = line[r]; continue }
                out = line[r]
                if (r in k) {
                    if (s[r] ~ / Bus Policy$/) { count = 1; v[1] = substr(out, length(k[r]) + 2) }
                    else count = split(substr(out, length(k[r]) + 2), v, ";")
                    rest = ""; dropped = 0
                    for (i = 1; i <= count; i++) {
                        if (v[i] == "") continue
                        if (((s[r], k[r], v[i]) in group) && full[group[s[r], k[r], v[i]]]) dropped++
                        else rest = rest (rest == "" ? "" : ";") v[i]
                    }
                    if (dropped) {
                        if (rest == "") continue
                        out = k[r] "=" rest (line[r] ~ /;$/ ? ";" : "")
                    }
                }
                if (header != "") { print header; header = "" }
                print out
            }
        }' "$1" - < "$2"
}

show() { # 参数：文件、是否为用户级
    local file=$1 text safe_file name status=0 name_status=0
    safe_file=$(printf '%s' "$file" | sanitize 1) || name_status=$?
    [ "$name_status" = 0 ] || [ "$name_status" = 3 ] || exit "$name_status"
    [ -r "$file" ] || { echo "错误：无法读取 $safe_file" >&2; exit 1; }
    echo "${bold}========== $safe_file ==========${reset}"
    text=$(sanitize < "$file") || status=$?
    [ "$status" = 0 ] || [ "$status" = 3 ] || exit "$status"
    if [ "$status" = 3 ] || [ "$name_status" = 3 ]; then
        echo "${red}⚠ 文件含控制字符、不可见字符或非法 UTF-8，已转义为 <XX>；请人工检查。${reset}"
    elif [ "$fold" = true ] && [ "$2" = true ]; then
        name=${file##*/}
        local folded
        folded=$(fold_file <(expected "$name") "$file") || status=$?
        if [ "$status" = 6 ]; then
            status=5
            if [[ "$(flatpak --version 2>/dev/null)" == "Flatpak 1.16."* ]]; then
                status=0
                folded=$(fold_file <(expected "$name") "$file" 1) || status=$?
            fi
        fi
        case "$status" in
            0) text=$folded ;;
            4) echo "${yellow}注意：文件写法不规范或与 lockdown 条目冲突，不折叠。${reset}" ;;
            5) ;;
            *) exit "$status" ;;
        esac
    fi
    printf '%s\n\n' "$text"
}

# 与 lockdown.sh 的判断一致；LOCKDOWN_OS_RELEASE 供 tests/test.sh 使用。
secureblue=0
if grep -q secureblue "${LOCKDOWN_OS_RELEASE:-/etc/os-release}" 2>/dev/null; then secureblue=1; fi

user_dir="${FLATPAK_USER_DIR:-${XDG_DATA_HOME:-${HOME}/.local/share}/flatpak}"
system_dir="${FLATPAK_SYSTEM_DIR:-/var/lib/flatpak}"

found=false is_user=true
for dir in "$user_dir" "$system_dir"; do
    [ ! -d "$dir" ] || [ -x "$dir" ] || { echo "错误：无法读取 $(safe "$dir")" >&2; exit 1; }
    if [ -d "$dir/overrides" ]; then
        # 文件名也可能含换行，用 NUL 分隔；wait 取回 find/sort 的退出状态。
        mapfile -d '' files < <(find -L "$dir/overrides" -maxdepth 1 -type f -print0 | sort -z)
        wait $!
        for file in "${files[@]}"; do
            show "$file" "$is_user"
            found=true
        done
    fi
    is_user=false
done

[ "$found" = true ] || echo "没有任何 override。"
