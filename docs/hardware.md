# Uhale 15X1 (SSA) — Hardware & Firmware Notes

Hardware and firmware profile for the Uhale-branded 15.6" digital photo frame
(`SSA 15X1`, `rk3326c`), probed via ADB.

## Overview

| Field | Value |
|---|---|
| Manufacturer / Model | `SSA` / `15X1` |
| Board / Device | `rk3326c` (`rockchip,rk3326-863-lp3-v10`, `rk30board`) |
| SoC | Rockchip RK3326 (quad-core Cortex-A35) |
| CPU ABIs | `arm64-v8a`, `armeabi-v7a`, `armeabi` (**64-bit userspace**) |
| Android Version | 8.1.0 (API 27, `OPM5.171019.019`, `user/release-keys`) |
| Display | **1920×1080** (`240 dpi`, 15.6") |
| RAM | 1 GB (`954 MB` usable + `358 MB` zram swap) |
| Storage | 32 GB eMMC (`1.4 GB` `/system`, `26 GB` `/data`, `350 MB` `/vendor`, `108 MB` `/oem`) |
| Wi-Fi | AIC8800 SDIO (`aicwf_sdio` `C8A1:C08D`, `aicbsp_sdio` `C8A1:C18D`) |
| Bluetooth | HAL present (`android.hardware.bluetooth@1.0-service`), `bluetooth_manager` disabled in framework |
| Sensors | 1× Accelerometer (`android.sensor.accelerometer`); no ambient light sensor |
| USB Gadget ID | `2207:0006` (Rockchip, `Manufacturer: SSA`, `Product: 15X1`, `bcdDevice: 3.10`) |

## Root, Security & Partitions

- **Root out of the box**: Despite being a `user/release-keys` build (`ro.debuggable=0`, `ro.secure=1`), the stock firmware ships SuperSU `daemonsu` (`/vendor/bin/rootsudaemon.sh` + `/system/xbin/su`).
  - `/system/xbin/su 0 id` returns `uid=0(root)` directly from `adb shell` (no bootloader unlock or MaskROM flash required).
  - SELinux runs in **`Permissive`** mode (`androidboot.selinux=permissive`).
  - `/system`, `/vendor`, and `/oem` are mounted directly from raw eMMC ext4 partitions with **no `dm-verity`** (`/oem` is already mounted `rw`).
- **eMMC Block Path**: `/dev/block/platform/ff390000.dwmmc/by-name/`
  - Partitions: `uboot`, `trust`, `misc`, `resource`, `kernel`, `boot`, `recovery`, `backup`, `security`, `cache`, `system`, `metadata`, `vendor`, `oem`, `frp`, `userdata`.
- **Boot assets**:
  - Boot animation exists in both `/oem/media/bootanimation.zip` and `/system/media/bootanimation.zip` (`/oem/media/` overrides `/system/media/` on Rockchip Android 8.1).
  - **Critical `bootanim.rc` quirk**: Just like the Frameo 159K, Rockchip's `/system/bin/bootanimation` waits for `sys.bootanim.exit=1` (previously set by `com.zeasn.frame`), NOT Android's standard `service.bootanim.exit=1`. After removing `com.zeasn.frame`, append `on property:service.bootanim.exit=1` → `setprop sys.bootanim.exit 1` / `stop bootanim` to `/system/etc/init/bootanim.rc`, or the boot spinner stays on screen forever.
  - Static boot logos are 1920×1080 8-bit 255-color BMPs (`2,074,674` B) stored in `RSCE` containers in **both** `resource` (`logo.bmp`, `logo_kernel.bmp`) and `boot`'s `second` stage (`logo.bmp`, `logo_kernel.bmp`). `boot.img` has no AVB signature.

## Stock Vendor Apps & Bloatware

| Package | Path | Notes |
|---|---|---|
| `com.zeasn.frame` | `/system/priv-app/zhixiang/zhixiang.apk` | Stock Uhale / Zeasn frame app; runs as `uid=1000 (system)` (~190 MB RAM) and invokes `daemonsu:1000` |
| `com.adups.fota` | `/system/app/FotaUpdate/FotaUpdate.apk` | Adups FOTA spyware/updater, runs persistently in background |
| `com.mxtech.videoplayer.ad` | `/oem/bundled_persist-app/MX_Player/MX_Player.apk` | Ad-supported MX Player preinstalled in `/oem` |
| `com.DeviceTest` | `/system/app/DeviceTest/DeviceTest.apk` | Factory test app |
| `com.android.rk` | `/system/app/RkExplorer/RkExplorer.apk` | Stock Rockchip file explorer |
| `org.chromium.webview_shell` | `/system/app/Browser2/Browser2.apk` | Minimal WebView shell browser |
| `android.rk.RockVideoPlayer` | `/vendor/app/Rk4kVideoPlayer/Rk4kVideoPlayer.apk` | Stock Rockchip video player |

## USB Notes

- USB debugging is off by default; enable it in Android Settings → About → tap Build number 7× → Developer options → USB debugging.
- While stock `com.zeasn.frame` is active, the USB connection may drop intermittently (the vendor app appears to manage USB OTG mode). Switching to TCP ADB (`adb tcpip 5555`) avoids USB drops once connected to Wi-Fi.
- Unlike the 32-bit-only Frameo 159K (`rk3326`), this `rk3326c` firmware supports **64-bit `arm64-v8a`**, so `PictureFrame-*-armv8.apk` runs natively alongside 32-bit `SSLauncher` and companion apps.
