#!/usr/bin/env bash
# Strip Uhale, Adups FOTA spyware, MX Player, and Rockchip bloatware from an RK3326 Uhale frame,
# set SSLauncher as default Home, and install the mandatory /system/etc/init/bootanim.rc exit fix.
#
# Prerequisite: Install SSLauncher (com.vibecoding.frame159klauncher) first!
# Usage: ./debloat-uhale-rk3326.sh [adb-serial-or-ip:5555]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOTANIM_RC="${SCRIPT_DIR}/bootanim.rc"

ADB_ARGS=()
if [[ $# -ge 1 ]]; then
  ADB_ARGS=(-s "$1")
fi

if [[ ! -f "${BOOTANIM_RC}" ]]; then
  echo "ERROR: Missing ${BOOTANIM_RC}" >&2
  exit 1
fi

echo "Checking SSLauncher is installed before removing stock Uhale home app..."
if ! adb "${ADB_ARGS[@]}" shell "pm list packages com.vibecoding.frame159klauncher" | grep -q "com.vibecoding.frame159klauncher"; then
  echo "ERROR: com.vibecoding.frame159klauncher (SSLauncher) is NOT installed yet!" >&2
  echo "Install SSLauncher first so the device keeps a valid Home launcher." >&2
  exit 1
fi

echo "Pushing patched bootanim.rc..."
adb "${ADB_ARGS[@]}" push "${BOOTANIM_RC}" /data/local/tmp/bootanim.rc

echo "Setting SSLauncher as default Home, stripping spyware/bloatware, and patching bootanim.rc..."
adb "${ADB_ARGS[@]}" shell '/system/xbin/su -c "
  set -e
  cmd package set-home-activity com.vibecoding.frame159klauncher/com.vibecoding.aeezolauncher.MainActivity
  appops set com.vibecoding.frame159klauncher SYSTEM_ALERT_WINDOW allow

  am force-stop com.zeasn.frame com.adups.fota com.mxtech.videoplayer.ad com.DeviceTest com.android.rk org.chromium.webview_shell android.rk.RockVideoPlayer 2>/dev/null || true

  mount -o rw,remount /system
  mount -o rw,remount /vendor
  mount -o rw,remount /oem

  rm -rf \
    /system/priv-app/zhixiang \
    /system/app/FotaUpdate \
    /system/app/DeviceTest \
    /system/app/RkExplorer \
    /system/app/Browser2 \
    /system/app/PhotoTable \
    /vendor/app/Rk4kVideoPlayer \
    /oem/bundled_persist-app/MX_Player

  rm -rf \
    /data/data/com.zeasn.frame /data/user/0/com.zeasn.frame \
    /data/data/com.adups.fota /data/user/0/com.adups.fota \
    /data/data/com.mxtech.videoplayer.ad /data/user/0/com.mxtech.videoplayer.ad

  cp /data/local/tmp/bootanim.rc /system/etc/init/bootanim.rc
  chmod 644 /system/etc/init/bootanim.rc
  chown root:root /system/etc/init/bootanim.rc
  rm -f /data/local/tmp/bootanim.rc

  sync
  echo DEBLOAT_COMPLETE
"'

echo "Done! Install PictureFrame (-armv8.apk) and reboot to purge removed package caches."
