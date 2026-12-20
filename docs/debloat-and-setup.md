# Debloating & Open-Source Setup Guide (`uhale-rk3326`)

Step-by-step instructions to free a Rockchip RK3326 Uhale frame (`SSA 15X1` / `rk3326c`) and install [PictureFrame](https://github.com/maxfridbe/PictureFrame) + [SSLauncher](https://github.com/maxfridbe/SSLauncher).

> **Important:** Always install a replacement Home launcher (`SSLauncher`) and patch `/system/etc/init/bootanim.rc` **before** rebooting after removing `com.zeasn.frame`.

---

## 1. Enable ADB (USB → Wi-Fi)

1. Connect the frame to Wi-Fi during stock setup (or via Android Settings → Wi-Fi).
2. Open Android Settings → **About** → tap **Build number** 7 times to enable Developer options.
3. Open **Developer options** → enable **USB debugging**.
4. Connect a USB data cable to your computer (while powered by the frame's DC barrel adapter) and accept **Always allow from this computer** on the frame's screen.
5. **Switch to Wi-Fi ADB immediately:** Stock `com.zeasn.frame` periodically toggles USB gadget/host mode and drops the USB link every few seconds to minutes. `/vendor/build.prop` already sets `service.adb.tcp.port=5555`:
   ```bash
   # Find the frame's Wi-Fi IP
   adb shell "ip -4 addr show wlan0 | grep inet"
   adb tcpip 5555
   adb connect <FRAME_IP>:5555
   ```
   Accept the RSA debugging prompt on the screen if it appears again for the TCP connection. Once `com.zeasn.frame` is removed, USB ADB becomes completely stable as well.

### Root Shell Syntax Note (`daemonsu`)

This firmware ships SuperSU `daemonsu` (`/system/xbin/su`). Pass shell strings using **`/system/xbin/su -c "..."`** rather than `/system/xbin/su 0 sh -c "..."` (which splits arguments unexpectedly on SuperSU and can cause `dd` or pipelines to hang reading stdin):

```bash
adb -s <TARGET> shell '/system/xbin/su -c "id"'
# uid=0(root) gid=0(root) groups=0(root) context=u:r:toolbox:s0
```

---

## 2. Probe & Back Up Stock Partitions

Run the read-only probe first to confirm your board matches `rk3326c` / `ff390000.dwmmc`:

```bash
./scripts/probe-uhale-rk3326.sh <TARGET>
```

Back up `resource`, `boot`, and `/oem/media/bootanimation.zip` before modifying any partitions (note Android's `dd` requires numeric `bs=1048576`, not `bs=1M`):

```bash
mkdir -p backups
adb -s <TARGET> shell '/system/xbin/su -c "
  dd if=/dev/block/platform/ff390000.dwmmc/by-name/resource of=/data/local/tmp/resource.img bs=1048576
  dd if=/dev/block/platform/ff390000.dwmmc/by-name/boot of=/data/local/tmp/boot.img bs=1048576
  cp /oem/media/bootanimation.zip /data/local/tmp/bootanimation.zip
  chmod 644 /data/local/tmp/resource.img /data/local/tmp/boot.img /data/local/tmp/bootanimation.zip
"'
adb -s <TARGET> pull /data/local/tmp/resource.img backups/
adb -s <TARGET> pull /data/local/tmp/boot.img backups/
adb -s <TARGET> pull /data/local/tmp/bootanimation.zip backups/
adb -s <TARGET> shell "rm -f /data/local/tmp/resource.img /data/local/tmp/boot.img /data/local/tmp/bootanimation.zip"
```

---

## 3. Install SSLauncher & Debloat

Download the latest release APKs:
- **SSLauncher** (`-armv7.apk`): https://github.com/maxfridbe/SSLauncher/releases/latest
- **PictureFrame** (**`-armv8.apk`** for native 64-bit): https://github.com/maxfridbe/PictureFrame/releases/latest
- Optional companion apps: **Obtainium**, **Firefox** (+ uBlock Origin), **PipePipe** (`arm64-v8a`), **SmartTube** (`arm64-v8a`), **VLC**, **Material Files**.

Install `SSLauncher` first, then run the debloat script (which verifies `SSLauncher` is installed, sets it as the default Home activity, removes all spyware/bloatware from `/system`, `/vendor`, and `/oem`, and installs [`scripts/bootanim.rc`](../scripts/bootanim.rc)):

```bash
adb -s <TARGET> install -r SSLauncher-*-armv7.apk
./scripts/debloat-uhale-rk3326.sh <TARGET>
```

---

## 4. Install PictureFrame & Companion Apps

```bash
adb -s <TARGET> install -r PictureFrame-*-armv8.apk
# Optional companion apps:
adb -s <TARGET> install -r dev.imranr.obtainium.apk
adb -s <TARGET> install -r PipePipe_*-arm64-v8a-release.apk
adb -s <TARGET> install -r SmartTube_stable_*_arm64-v8a.apk
adb -s <TARGET> install -r org.mozilla.firefox.apk
adb -s <TARGET> install -r vlc_*.apk
adb -s <TARGET> install -r me.zhanghai.android.files.apk
```

Configure display settings, permissions, and device name:

```bash
adb -s <TARGET> shell '/system/xbin/su -c "
  mkdir -p /sdcard/BootThemes /sdcard/Pictures
  echo MyPictureFrame > /sdcard/BootThemes/device_name.txt
  settings put global device_name MyPictureFrame
  settings put global stay_on_while_plugged_in 7
  settings put system screen_off_timeout 2147483647
  settings put system accelerometer_rotation 1
  settings put secure enabled_accessibility_services com.vibecoding.frame159klauncher/com.vibecoding.aeezolauncher.NavAccessibilityService
  settings put secure accessibility_enabled 1
  appops set com.vibecoding.frame159klauncher SYSTEM_ALERT_WINDOW allow
  appops set dev.imranr.obtainium REQUEST_INSTALL_PACKAGES allow
  pm grant com.vibecoding.frameviewer android.permission.READ_EXTERNAL_STORAGE
  pm grant com.vibecoding.frameviewer android.permission.WRITE_EXTERNAL_STORAGE
"'
```

### Obtainium Auto-Update Notes

Obtainium stores its tracked app JSON configs in external storage at `/sdcard/Android/data/dev.imranr.obtainium/files/app_data/`.
- For **PictureFrame**, set the APK filter regex to `armv8\.apk$` so this 64-bit board tracks native `arm64-v8a` builds.
- For **SSLauncher**, set the APK filter regex to `armv7\.apk$`.
- For **PipePipe** and **SmartTube**, filter for `arm64-v8a` APKs.

---

## 5. Custom Boot Logo & Boot Animation (Optional)

The RK3326 bootloader and kernel read 1920×1080 8-bit 255-color BMPs (`2,074,674` bytes) from `RSCE` tables inside **both** `resource` and `boot` (`second` stage). `boot.img` has no AVB signature on this firmware.

1. Patch both backed-up images with your custom 1920×1080 logo:
   ```bash
   python3 scripts/patch-boot-logo-rsce.py my_logo.png \
     backups/resource.img backups/boot.img \
     backups/custom_resource.img backups/custom_boot.img
   ```
2. Flash both partitions and (optionally) replace the boot animation in **both** `/oem/media/bootanimation.zip` and `/system/media/bootanimation.zip` (note: `bootanimation.zip` must be created with **STORE / zero compression**, `ZIP_STORED`):
   ```bash
   adb -s <TARGET> push backups/custom_resource.img /data/local/tmp/custom_resource.img
   adb -s <TARGET> push backups/custom_boot.img /data/local/tmp/custom_boot.img
   adb -s <TARGET> shell '/system/xbin/su -c "
     dd if=/data/local/tmp/custom_resource.img of=/dev/block/platform/ff390000.dwmmc/by-name/resource bs=1048576
     dd if=/data/local/tmp/custom_boot.img of=/dev/block/platform/ff390000.dwmmc/by-name/boot bs=1048576
     rm -f /data/local/tmp/custom_resource.img /data/local/tmp/custom_boot.img
     sync
   "'
   ```
3. Reboot to purge removed system package caches and verify the custom boot logo, boot animation auto-exit, and automatic launch into `PictureFrame`:
   ```bash
   adb -s <TARGET> reboot
   ```
