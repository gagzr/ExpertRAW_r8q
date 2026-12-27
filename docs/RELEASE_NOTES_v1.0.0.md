**ExpertRAW_r8q `v1.0.0`** — makes Samsung Expert RAW work on the Galaxy S20 FE 5G (`r8q`, One UI 8–9.x custom ROMs).

### How to Install
- **Step 1: Download and Install the Expert RAW app** — [ExpertRAW_6.0.02.8_r8q_v3.4.apk (Pixeldrain)](https://pixeldrain.com/u/7aNEV9mR) *(One UI 9.x / Android 17 · One UI 8.x needs a separate build)*
- **Step 2: Flash the module** — download `ExpertRAW_r8q-v1.0.0-module.zip` below and flash it in KernelSU / BakaSU / ReSukiSU / Magisk *(remove any older `expertraw_r8q_fix` test module first)*
- **Step 3: Reboot** — first boot configures everything automatically (~4s).

<details>
<summary><strong>Read more (details, checksums & credits)</strong></summary>

### What's included
- `ExpertRAW_r8q-v1.0.0-module.zip` — pure POSIX shell + `busybox` KernelSU / Magisk module (no proprietary APKs or vendor `.so` binaries bundled).
- `SHA256SUMS.txt` — module zip checksum.
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` override, on-device `chi_patch.sh` `multiFrameEv` HAL patcher, APK SHA-256 check, FBE-aware `/data/sec` permissions, and `config.prop` overrides.

### Companion APK checksum
- File: `ExpertRAW_6.0.02.8_r8q_v3.4.apk` (`299,812,204` bytes)
- SHA-256: `F4ED1B9B5BDABB10E4F554E57546C6025391EE616D9E01A50D4D6D68584E9BC8`

### Verified on
- `r8q` · **Raito ROM** (One UI 9 Port for S20FE 5G · Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (clean flash, `W`/`UW`/`T`/`Front`, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto `Short`).

### Credits
- [**rsta**](https://t.me/s20feoneui95) — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

</details>
