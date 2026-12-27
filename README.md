# Expert RAW for Samsung Galaxy S20FE 5G (r8q)

Working KernelSU / Magisk companion module for **Samsung Expert RAW `6.0.02.8`** on **Galaxy S20 FE 5G (`r8q`)** running One UI 8–9.x custom ROM ports.

## What it does
- **Dynamic model spoof (`post-fs-data.sh`):** Auto-detects a supported Samsung model from `ro.product.system.name` / `system_ext.name` / `device` (fallback `dm1qxxx`) so Expert RAW passes its device check without hardcoding a single port.
- **Pre-zygote platform version (`post-fs-data.sh`):** Bind-mounts `SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION` before zygote preload (`17.06.01` on One UI 9.x / SDK 37, verified; `16.05.01` / `16.01.01` best-effort defaults on One UI 8.x / SDK 36, untested).
- **Dynamic CHI HAL patcher (`chi_patch.sh`):** Patches your device's stock `/vendor/lib64/hw/com.qti.chi.override.so` locally on first boot (~4s, pure `busybox`, no hardcoded offsets) to write `samsung.android.sensor.multiFrameEv`, fixing the dark `-4 EV` reference-frame bug. Cached by SHA-256 and safely skipped if a HAL doesn't match.
- **APK SHA-256 check (`service.sh`):** Verifies the installed Expert RAW APK identity instead of blindly overlaying unknown builds.
- **Permissions & SELinux (`service.sh`, `sepolicy.rule`):** Creates `/data/sec/camera/galaxyraw` and `/data/sec/log` (`2770`, `<uid>:vendor_secdir`) after FBE unlock and applies required SELinux rules.

## Screenshots
| Viewfinder | Labs Menu | Virtual Aperture | ND Filter | Astrophoto |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/viewfinder.png" width="160" alt="Viewfinder" /> | <img src="docs/screenshots/labs.png" width="160" alt="Labs menu" /> | <img src="docs/screenshots/virtual-aperture.png" width="160" alt="Virtual Aperture" /> | <img src="docs/screenshots/nd-filter.png" width="160" alt="ND Filter" /> | <img src="docs/screenshots/astrophoto.png" width="160" alt="Astrophoto" /> |

## Install
1. **Companion APK:** A companion APK link will be added later — otherwise bring your own compatible `com.samsung.android.app.galaxyraw` **`6.0.02.8`** build *(One UI 8.x / SDK 36 requires a separate One UI 8.x APK branch)*.
2. **Module:** Flash `ExpertRAW_r8q-v1.0.0-module.zip` from [Releases](../../releases) in KernelSU / BakaSU / ReSukiSU / Magisk. *(Remove any older `expertraw_r8q_fix` test module first.)*
3. **Reboot.** First boot patches and caches `com.qti.chi.override.so` automatically.
4. Check `/data/adb/modules/expertraw_r8q/boot.log` if anything fails.

## Optional overrides (`config.prop`)
Edit `/data/adb/modules/expertraw_r8q/config.prop` and reboot (preserved across upgrades):

```ini
#FORCE_MODEL=dm1qxxx
#FORCE_PLATFORM_VERSION=17.06.01
#FORCE_CHI_PATCH=auto   # auto | force_pattern | off
```

## Revert
Disable or uninstall the module in your root manager and reboot. System, vendor, Stock Camera, and SELinux return completely to stock.

## Build from source
```bash
python3 scripts/build_module.py
```

## Tested on
- `r8q` · **Raito ROM** (One UI 9 Port for S20FE 5G · Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (clean flash, all 4 cameras, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto `Short`).
- Other One UI 9.x ports and One UI 8.x (`SDK 36`) are auto-detected but untested.

## Credits
- **rsta** — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` ownership design, `classes3.dex` maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so`, and base `libarcsoft_swndfilter.so` stub).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

---

No proprietary APKs or vendor `.so` binaries are bundled. Nothing on `/system` or `/vendor` is permanently modified.
