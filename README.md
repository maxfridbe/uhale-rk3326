# uhale-rk3326

Hardware documentation, debloating scripts, and DIY conversion guide for **Uhale-branded Rockchip RK3326 digital photo frames** (tested on the 15.6" `SSA 15X1` / `DPF1501`, board `rk3326c`, Android 8.1.0 64-bit).

Convert a stock Uhale / Zeasn frame—removing Adups FOTA spyware, the vendor cloud frame app, and ad-supported bloatware—into a clean, local-first, open-source digital picture frame running:
- [**PictureFrame**](https://github.com/maxfridbe/PictureFrame) — Rust/GLES2 fullscreen slideshow, clock, weather, live satellite, internet radio, alarms, and local Quick Share portal (**native 64-bit `arm64-v8a`**)
- [**SSLauncher**](https://github.com/maxfridbe/SSLauncher) — lightweight Android launcher with auto-hiding floating navigation taskbar & Start Menu

## Quick Specs (`SSA 15X1` / `rk3326c`)

| Component | Details |
|---|---|
| SoC | Rockchip RK3326 (quad-core Cortex-A35, **`arm64-v8a` + `armeabi-v7a`**) |
| Display | 1920×1080 Full HD (`240 dpi`, 15.6") |
| RAM / Storage | 1 GB RAM (+ 358 MB zram) · 32 GB eMMC (~25 GB free `/data`) |
| Android | 8.1.0 (API 27, `user/release-keys`, SELinux `Permissive`, **no `dm-verity`**) |
| Root | Pre-installed SuperSU `daemonsu` (`/vendor/bin/rootsudaemon.sh` + `/system/xbin/su`) |
| Wi-Fi | AIC8800 SDIO (`aicwf_sdio` `C8A1:C08D`); `service.adb.tcp.port=5555` enabled by default |
| Sensors | Hardware accelerometer (auto-rotate supported); no ambient light sensor |

## Why This Board Is Easy to Free

1. **No MaskROM or bootloader unlock needed:** Stock firmware runs `daemonsu` as root with SELinux `Permissive` and raw ext4 mounts (no `dm-verity`) on `/system`, `/vendor`, and `/oem`.
2. **64-bit userspace:** Unlike 32-bit-only RK3326 Frameo 159K frames, `rk3326c` runs 64-bit `arm64-v8a` APKs natively.
3. **One mandatory gotcha (`bootanim.rc`):** Just like RK3326 Frameo frames, Rockchip's `/system/bin/bootanimation` waits for `sys.bootanim.exit=1` (previously set by Uhale's `com.zeasn.frame`). You **must** patch `/system/etc/init/bootanim.rc` when removing Uhale, or the boot animation will spin forever on top of Android.

## Repository Contents

- [`docs/hardware.md`](docs/hardware.md) — full hardware, partition layout, `daemonsu`, RSCE boot logo, and stock package audit
- [`docs/debloat-and-setup.md`](docs/debloat-and-setup.md) — step-by-step ADB setup, debloating, `bootanim.rc` fix, app installation, Obtainium tracking, and custom boot logo / spinner flashing
- [`scripts/probe-uhale-rk3326.sh`](scripts/probe-uhale-rk3326.sh) — read-only hardware, root, partition, and package probe
- [`scripts/debloat-uhale-rk3326.sh`](scripts/debloat-uhale-rk3326.sh) — strips Uhale, Adups FOTA, MX Player, and Rockchip bloatware and installs the `bootanim.rc` fix
- [`scripts/bootanim.rc`](scripts/bootanim.rc) — patched `/system/etc/init/bootanim.rc`
- [`scripts/patch-boot-logo-rsce.py`](scripts/patch-boot-logo-rsce.py) — converts any image to an exact 1920×1080 8-bit 255-color BMP (`2,074,674` bytes) and patches `logo.bmp` & `logo_kernel.bmp` inside `resource.img` and `boot.img`

## Related Frame Guides

- [**frameo-159k**](https://github.com/maxfridbe/frameo-159k) — Rockchip RK3326 Frameo 159K (32-bit Android 8.1)
- [**dragontouch-classic15pro**](https://github.com/maxfridbe/dragontouch-classic15pro) — Allwinner A33 Dragon Touch Classic 15 Pro (Android 4.4.2 KitKat)
