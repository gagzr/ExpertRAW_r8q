**ExpertRAW_r8q `v1.0.2`** â€” stable release with automatic `floating_feature.xml` coexistence (`fullaodenable` fix), cross-ROM/root hardening, and updated **`v3.7`** companion APK support for Galaxy S20 FE 5G (`r8q`).

### How to Install
- **Step 1: Download and Install the Expert RAW app** â€” **Recommended `v3.7`:** [ExpertRAW_6.0.02.8_r8q_v3.7 (Pixeldrain)](https://pixeldrain.com/u/Bu3eBTfx) *(One UI 9.x / Android 17 Â· SHA-256 below)* Â· *`v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) remains supported.*
  - Keep **Disable post-processing OFF** in Expert RAW Settings (turning it ON forces single-frame capture and overexposes Back 1Ã—).
- **Step 2: Flash the module** â€” download `ExpertRAW_r8q-v1.0.2-module.zip` (`23147` bytes) below and flash it in KernelSU / BakaSU / ReSukiSU / APatch / Magisk *(remove any older `expertraw_r8q_fix` test module first)*.
- **Step 3: Reboot** â€” first boot patches and caches `com.qti.chi.override.so` automatically (~4s).

<details>
<summary><strong>Read more (changes, checksums & credits)</strong></summary>

### What's new since `v1.0.0`
- **Automatic `floating_feature.xml` coexistence (`post-mount.sh`):** Runs after all modules' `post-fs-data.sh` and magic-mount overlays, before zygote (KernelSU / BakaSU / ReSukiSU / APatch). If another module (e.g. `fullaodenable`) replaced or hid `/system/etc/floating_feature.xml`, it re-injects `GALAXYRAW_PLATFORM_VERSION` into the active file while preserving that module's flags.
- **Hardened `GALAXYRAW_PLATFORM_VERSION` handling (`ff_xml.sh`):** Shared comment-aware XML parser/rewriter that validates existing values, handles self-closing/multi-line/whitespace/duplicate tags, and verifies `mounted:*` / `mounted_pm:*` / `existing:*` after boot.
- **Cross-root `resetprop` & Magisk installer:** Quoted `run_resetprop` across KernelSU / BakaSU / ReSukiSU / APatch / Magisk + `META-INF/com/google/android/update-binary` for Magisk v20.4+ flashing.
- **CHI cache security & patcher fixes:** `cache/` `0755`, cleared on upgrade, keyed by stock SHA + `chi_patch.sh` SHA prefix, cached `.so` SHA-256 verified before mounting, `FORCE_CHI_PATCH=known_only` option, ring buffer `64 â†’ 128`, already-patched upper bound fix, and post-patch ELF/hook-word validation.
- **Lighter & clearer `service.sh`:** Removed dead overlay code, replaced `15s` `pm path` loop with `60s` `packages.list`/`stat` watcher (+ 2s initial FBE retry window), logs `sepolicy` apply failures, verifies `UID:GID:2770` on both `/data/sec/camera/galaxyraw` and `/data/sec/log`, flags unpatched official/Morphe APKs as `installed_apk_unsupported`, and validates `ff_xml.sh` during install.
- **Companion APK `v3.7` support (`R8Q_PATCHED_V37_SHA`):**
  - Removes the `CamCapability.c == "1"` single-frame block in `ExpertRawPhotoMaker.isSingleFrameCondition()`, enabling 16-frame stacking + `AI_NR_RGB` on front `IMX616`. *(Note: `r8q`'s front AEC HAL still fires all 16 frames at `EV 0` without `-4/-2` bracketing.)*
  - Balances `USM_EXT_ExpertRaw_Default` uniformly to `3.0 / 1.5` across center, corners, and ISO `0â€“2500` (replacing the harsh `4.0â€“6.0 / 3.0` fallback shared by `IMX555_r8q`, `IMX616`, and `HI847`).
  - Preserves [**rsta**](https://t.me/s20feoneui95)'s `MFP40` `blackLevel=0` patch.

### Checksums
- **Module zip:** `ExpertRAW_r8q-v1.0.2-module.zip` (`23147` bytes)
  - SHA-256: `BFCAEDF83801E7444BDCFE770FF3E2AF056DF8F397EE90C7E763EBE5338CCD45`
- **Companion APK (`v3.7`, recommended):** `ExpertRAW_6.0.02.8_r8q_v3.7_usm_balanced.apk` (`299,812,204` bytes)
  - SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5`
- **Companion APK (`v3.4`, previous):** `ExpertRAW_6.0.02.8_r8q_v3.4.apk` (`299,812,204` bytes)
  - SHA-256: `F4ED1B9B5BDABB10E4F554E57546C6025391EE616D9E01A50D4D6D68584E9BC8`

### Verified on / Untested
- **Verified:** `r8q` Â· **Raito ROM** (One UI 9.0 / Android 17 / SDK 37, `dm1q` base) Â· BakaSU (`ksud 1.0.0`) Â· SELinux `Enforcing` (cold boot verified, `v3.7` Back 1Ã— / Front `IMX616` / Tele `HI847`, and user-confirmed `fullaodenable` coexistence).
- **Untested:** One UI 8.x (`SDK 36`, requires separate APK branch), Magisk *(does not execute `post-mount.sh`)*, and APatch.

### Credits
- [**rsta**](https://t.me/s20feoneui95) â€” Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** â€” [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

Samsung firmware components remain the property of Samsung. This project is not affiliated with or endorsed by Samsung.

</details>
