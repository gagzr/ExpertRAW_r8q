Initial binary-free release of **ExpertRAW_r8q** for Galaxy S20 FE 5G (`r8q`, One UI 8–9.x custom ROM ports).

### What's included
- `ExpertRAW_r8q-v1.0.0-module.zip` — pure POSIX shell + `busybox` KernelSU / Magisk module (no proprietary APKs or vendor `.so` binaries bundled).
- `SHA256SUMS.txt` — zip checksum.
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` override, on-device `chi_patch.sh` `multiFrameEv` HAL patcher, APK SHA-256 check, FBE-aware `/data/sec` permissions, and `config.prop` overrides.

### Install
1. **Companion APK:** Download and install [ExpertRAW_6.0.02.8_r8q_v3.4.apk (Pixeldrain)](https://pixeldrain.com/u/7aNEV9mR) — `299,812,204` bytes, SHA-256 `F4ED1B9B5BDABB10E4F554E57546C6025391EE616D9E01A50D4D6D68584E9BC8` *(One UI 9.x / SDK 37; One UI 8.x / SDK 36 needs a separate One UI 8.x APK branch)*.
2. Flash `ExpertRAW_r8q-v1.0.0-module.zip` in KernelSU / BakaSU / ReSukiSU / Magisk *(remove any older `expertraw_r8q_fix` test module first)*.
3. Reboot. First boot patches and caches `/vendor/lib64/hw/com.qti.chi.override.so` locally (~4s).

### Verified on
- `r8q` · **Raito ROM** (One UI 9 Port for S20FE 5G · Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (clean flash, `W`/`UW`/`T`/`Front`, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto `Short`).

### Credits
- **rsta** — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).
