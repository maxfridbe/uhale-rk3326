#!/usr/bin/env bash
# Read-only hardware, root, partition, and vendor package probe for Uhale RK3326 frames.
# Usage: ./probe-uhale-rk3326.sh [adb-serial-or-ip:5555]
set -euo pipefail

ADB_ARGS=()
if [[ $# -ge 1 ]]; then
  ADB_ARGS=(-s "$1")
fi

adb "${ADB_ARGS[@]}" shell '
echo "=== DEVICE PROPS ==="
for p in ro.product.manufacturer ro.product.model ro.vendor.product.model ro.product.device ro.board.platform ro.build.version.release ro.build.version.sdk ro.build.type ro.product.cpu.abilist ro.build.fingerprint; do
  printf "%-28s %s\n" "$p" "$(getprop "$p")"
done

echo "=== DISPLAY ==="
wm size
wm density

echo "=== MEMORY & STORAGE ==="
free -m
df -h /system /data /vendor /oem 2>/dev/null

echo "=== ROOT & SELINUX ==="
ls -la /system/xbin/su /vendor/bin/rootsudaemon.sh 2>&1
getenforce
/system/xbin/su -c "id" 2>&1 || true

echo "=== MOUNTS (CHECK DM-VERITY) ==="
mount | grep -E " /system | /vendor | /oem |dm-" || true

echo "=== DEVICE TREE ==="
tr "\0" " " < /proc/device-tree/compatible 2>/dev/null; echo
cat /proc/device-tree/model 2>/dev/null; echo

echo "=== PARTITIONS ==="
ls -la /dev/block/platform/*/by-name/ 2>/dev/null

echo "=== SDIO WIFI/BT ==="
for u in /sys/bus/sdio/devices/*/uevent; do
  [ -f "$u" ] && echo "--- $u ---" && cat "$u"
done

echo "=== BOOTANIM ==="
ls -lh /oem/media/bootanimation.zip /system/media/bootanimation.zip 2>/dev/null
cat /system/etc/init/bootanim.rc 2>/dev/null

echo "=== VENDOR / OEM APPS ==="
ls /oem/bundled_persist-app /vendor/app 2>/dev/null
pm list packages -f | grep -iE "zeasn|uhale|adups|fota|mxtech|devicetest|rockchip|rk|browser|phototable" || true
'
