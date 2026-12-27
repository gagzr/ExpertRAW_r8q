<p align="center">
  <img src="docs/banner.jpg" alt="Samsung Expert RAW for Galaxy S20 FE 5G (r8q)" width="100%" />
</p>

# Expert RAW for Samsung Galaxy S20FE 5G (r8q)

Makes **Samsung Expert RAW** work on the **Galaxy S20 FE 5G (`r8q`)** running One UI 8–9.x custom ROMs.

## How to Install
1. **Be on a One UI ROM with root** — a One UI 9.x custom ROM for the S20 FE 5G (`r8q`), rooted with KernelSU, BakaSU, ReSukiSU, APatch, or Magisk *(One UI 8.x, APatch, and Magisk paths are included but untested)*.
2. **Download and install the Expert RAW application** — [ExpertRAW_6.0.02.8_r8q_v3.7 (Pixeldrain)](https://pixeldrain.com/u/Bu3eBTfx) *(One UI 9.x / Android 17 · SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5` · keep **Disable post-processing OFF** in Expert RAW Settings)*. Previous `v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) also works. One UI 8.x requires a separate One UI 8.x build.
3. **Flash the module from [Releases](../../releases)** — download the `.zip` file, flash it in your root manager, and **reboot**. *(Remove any older `expertraw_r8q_fix` test module first.)*

To revert completely, disable or uninstall the module in your root manager and reboot.

## Screenshots
| Viewfinder | Labs Menu | Virtual Aperture | ND Filter | Astrophoto |
| :---: | :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/viewfinder.png" width="160" alt="Viewfinder" /> | <img src="docs/screenshots/labs.png" width="160" alt="Labs menu" /> | <img src="docs/screenshots/virtual-aperture.png" width="160" alt="Virtual Aperture" /> | <img src="docs/screenshots/nd-filter.png" width="160" alt="ND Filter" /> | <img src="docs/screenshots/astrophoto.png" width="160" alt="Astrophoto" /> |

## Tested On
- **Raito ROM** (One UI 9 Port for S20FE 5G · Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing`
- Working: all 4 cameras, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto `Short`.
- Other One UI 9.x ports and One UI 8.x (`SDK 36`) are auto-detected but untested.

<details>
<summary><strong>Technical details & troubleshooting</strong></summary>

### What the module does
- **Dynamic model spoof (`post-fs-data.sh`):** Auto-detects a supported Samsung model from `ro.product.system.name` / `system_ext.name` / `device` (fallback `dm1qxxx`) so Expert RAW passes its device check.
- **Pre-zygote platform version (`post-fs-data.sh`, `post-mount.sh`):** Bind-mounts `SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION` before zygote preload (`17.06.01` on One UI 9.x / SDK 37; `16.05.01` / `16.01.01` defaults on One UI 8.x / SDK 36, untested). On KernelSU-family / APatch roots, `post-mount.sh` automatically re-injects the key into the active file if another module (e.g. `fullaodenable`) replaced `/system/etc/floating_feature.xml`, preserving that module's flags.
- **Dynamic CHI HAL patcher (`chi_patch.sh`):** Patches your stock `/vendor/lib64/hw/com.qti.chi.override.so` locally on first boot (~4s, pure `busybox`, no hardcoded offsets) to write `samsung.android.sensor.multiFrameEv`, fixing dark reference frames. Cached by SHA-256 and safely skipped if it doesn't match.
- **APK SHA-256 check (`service.sh`):** Verifies the installed Expert RAW APK identity and flags unsupported official/Morphe APKs clearly instead of treating them as patched.
- **Permissions & SELinux (`service.sh`, `sepolicy.rule`):** Creates and verifies `/data/sec/camera/galaxyraw` and `/data/sec/log` (`2770`, `<uid>:vendor_secdir`) after FBE unlock and applies required SELinux rules (`platform_app` → `sec_data_file`, inherited from `rsta` v2.0).

### Troubleshooting
Check `/data/adb/modules/expertraw_r8q/boot.log` if anything fails.

### Optional overrides (`config.prop`)
Edit `/data/adb/modules/expertraw_r8q/config.prop` and reboot (preserved across upgrades):

```ini
#FORCE_MODEL=dm1qxxx
#FORCE_PLATFORM_VERSION=17.06.01
#FORCE_CHI_PATCH=auto   # auto | known_only | force_pattern | off
```

### Build from source
```bash
python3 scripts/build_module.py
```

</details>

## Credits
- [**rsta**](https://t.me/s20feoneui95) — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` ownership design, `classes3.dex` maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so`, and base `libarcsoft_swndfilter.so` stub).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

---

*AI tools were used to assist with the development and fine-tuning of this project.*

Samsung firmware components remain the property of Samsung.

This project is not affiliated with or endorsed by Samsung.
