**ExpertRAW_r8q `v1.0.1-alpha`** *(pre-release)* — cross-ROM hardening update for Galaxy S20 FE 5G (`r8q`, One UI 9.x verified) plus updated **`v3.7`** companion APK support.

### How to Install
- **Step 1: Download and Install the Expert RAW app** — **Recommended `v3.7`:** [ExpertRAW_6.0.02.8_r8q_v3.7 (Pixeldrain)](https://pixeldrain.com/u/Bu3eBTfx) *(One UI 9.x / Android 17 · SHA-256 below)* · *`v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) remains supported.*
  - Keep **Disable post-processing OFF** in Expert RAW Settings (turning it ON forces single-frame capture and overexposes Back 1×).
- **Step 2: Flash the module** — download `ExpertRAW_r8q-v1.0.1-alpha-module.zip` below and flash it in KernelSU / BakaSU / ReSukiSU / Magisk *(remove any older `expertraw_r8q_fix` test module first)*.
- **Step 3: Reboot** — first boot patches and caches `com.qti.chi.override.so` automatically (~4s). If another module (e.g. `fullaodenable`) replaces `/system/etc/floating_feature.xml`, `boot.log` will flag `ff_overwritten_after_pfd`.

<details>
<summary><strong>Read more (changes, checksums & credits)</strong></summary>

### What changed in `v1.0.1-alpha` (module)
- **Cross-root `resetprop` & Magisk installer:** Quoted `run_resetprop` supporting KernelSU / BakaSU / ReSukiSU / APatch / Magisk + `META-INF/com/google/android/update-binary` for Magisk v20.4+ flashing.
- **Hardened `GALAXYRAW_PLATFORM_VERSION` check (`ff_xml.sh`):** Validates existing XML values (not just key presence), handles comments/whitespace/self-closing/multi-line/duplicate tags, and reports `ff_overwritten_after_pfd` after boot if another module replaces `/system/etc/floating_feature.xml`.
- **CHI cache security & patcher fixes:** `cache/` `0755`, cleared on upgrade, keyed by stock SHA + `chi_patch.sh` SHA prefix, cached `.so` SHA-256 verified before mounting, `FORCE_CHI_PATCH=known_only` option, ring buffer `64 → 128`, already-patched upper bound fix, and post-patch ELF/hook-word validation.
- **Lighter & more honest `service.sh`:** Removed dead overlay code, replaced `15s` `pm path` loop with `60s` `packages.list`/`stat` watcher (+ fast 2s FBE retry window), logs `sepolicy` apply failures, verifies `UID:GID:2770` on both `/data/sec/camera/galaxyraw` and `/data/sec/log`, flags unpatched official/Morphe APKs as `installed_apk_unsupported`, and validates `ff_xml.sh` during install.
- **Companion APK `v3.7` recognition:** Added `R8Q_PATCHED_V37_SHA` alongside `v3.4`–`v3.2`/`pre_nd`.

### What changed in companion APK `v3.7`
- **Front `IMX616` multi-frame stacking:** Removed the `CamCapability.c == "1"` early return in `ExpertRawPhotoMaker.isSingleFrameCondition()`, allowing 16-frame stacking + `AI_NR_RGB` (previously forced to 1 frame). *Note: `r8q`'s front AEC HAL (`TsAecFrontAlgoGetParamSnapshotExposure`) still fires all 16 frames at `EV 0` without `-4/-2` bracketing.*
- **Balanced sharpening (`USM_EXT_ExpertRaw_Default`):** Adjusted uniformly to `3.0 / 1.5` across center, corners, and all ISO `0–2500` entries (replacing the harsh `4.0–6.0 / 3.0` fallback shared by `IMX555_r8q`, `IMX616`, and `HI847`).
- Preserves [**rsta**](https://t.me/s20feoneui95)'s `MFP40` `blackLevel=0` patch (verified required on `r8q`).

### Checksums
- **Module zip:** `ExpertRAW_r8q-v1.0.1-alpha-module.zip` (`21,426` bytes)
  - SHA-256: `0716682B65611C92E548C6F8D967F11A52F903A0A6ED84DE952CC75404BBF251`
- **Companion APK (`v3.7`, recommended):** `ExpertRAW_6.0.02.8_r8q_v3.7_usm_balanced.apk` (`299,812,204` bytes)
  - SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5`
- **Companion APK (`v3.4`, previous):** `ExpertRAW_6.0.02.8_r8q_v3.4.apk` (`299,812,204` bytes)
  - SHA-256: `F4ED1B9B5BDABB10E4F554E57546C6025391EE616D9E01A50D4D6D68584E9BC8`

### Verified on / Untested
- **Verified:** `r8q` · **Raito ROM** (One UI 9.0 / Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (module cold boot + `v3.7` Back 1×, Front `IMX616`, and Tele `HI847` live logs).
- **Untested:** One UI 8.x (`SDK 36`, requires separate APK branch), Magisk, and APatch.

### Known conflict
- If another module (for example `fullaodenable`) bind-mounts `/system/etc/floating_feature.xml` after `expertraw_r8q`, Expert RAW will report incompatible. Add `<SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION>17.06.01</SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION>` to that module's `floating_feature.xml` or disable it.

### Credits
- [**rsta**](https://t.me/s20feoneui95) — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

Samsung firmware components remain the property of Samsung. This project is not affiliated with or endorsed by Samsung.

</details>
