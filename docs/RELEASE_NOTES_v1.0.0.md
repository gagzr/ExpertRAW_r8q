Initial binary-free release of **ExpertRAW_r8q** for Galaxy S20 FE 5G (`r8q`, One UI 8–9.x custom ROM ports).

### What's included
- `ExpertRAW_r8q-v1.0.0-module.zip` — pure POSIX shell + `busybox` KernelSU / Magisk module (no proprietary APKs or vendor `.so` binaries bundled).
- `SHA256SUMS.txt` — zip checksum.
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` override, on-device `chi_patch.sh` `multiFrameEv` HAL patcher, APK SHA-256 check, FBE-aware `/data/sec` permissions, and `config.prop` overrides.

### Install
1. **Companion APK:** A companion APK link will be added separately — or bring your own compatible `com.samsung.android.app.galaxyraw` `6.0.02.8` build *(One UI 8.x / SDK 36 needs a separate One UI 8.x APK branch)*.
2. Flash `ExpertRAW_r8q-v1.0.0-module.zip` in KernelSU / BakaSU / ReSukiSU / Magisk *(remove any older `expertraw_r8q_fix` test module first)*.
3. Reboot. First boot patches and caches `/vendor/lib64/hw/com.qti.chi.override.so` locally (~4s).

### Verified on
- `r8q` · Unica `3.2.1` (One UI 9.0 / Android 17 / SDK 37, `dm1q` port) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (clean flash, `W`/`UW`/`T`/`Front`, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto `Short`).

### Credits
- **rsta** — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).
