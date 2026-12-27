**ExpertRAW_r8q `v1.0.2-alpha`** *(pre-release)* — adds automatic `floating_feature.xml` coexistence via `post-mount.sh` (fixes conflicts with modules like `fullaodenable`), plus **`v3.7`** companion APK support.

### How to Install
- **Step 1: Download and Install the Expert RAW app** — **Recommended `v3.7`:** [ExpertRAW_6.0.02.8_r8q_v3.7 (Pixeldrain)](https://pixeldrain.com/u/Bu3eBTfx) *(One UI 9.x / Android 17 · SHA-256 below)* · *`v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) remains supported.*
  - Keep **Disable post-processing OFF** in Expert RAW Settings (turning it ON forces single-frame capture and overexposes Back 1×).
- **Step 2: Flash the module** — download `ExpertRAW_r8q-v1.0.2-alpha-module.zip` below and flash it in KernelSU / BakaSU / ReSukiSU / APatch / Magisk *(remove any older `expertraw_r8q_fix` test module first)*.
- **Step 3: Reboot** — first boot configures and caches `com.qti.chi.override.so` automatically (~4s).

<details>
<summary><strong>Read more (changes, checksums & credits)</strong></summary>

### What changed in `v1.0.2-alpha`
- **Automatic `floating_feature.xml` coexistence (`post-mount.sh`):** Runs after all modules' `post-fs-data.sh` and magic-mount overlays, before zygote (KernelSU / BakaSU / ReSukiSU / APatch). If another module (e.g. `fullaodenable`) replaced or hid `/system/etc/floating_feature.xml`, it re-injects `GALAXYRAW_PLATFORM_VERSION` into the *current* file (preserving Full AOD or other flags), bind-mounts `ff_post_mount.xml` on top, and logs `ff_post_mount_remounted` (`FF_STATE=mounted_pm:<val>`).
- **Post-boot validation (`service.sh`):** `check_ff_after_boot()` now validates `mounted_pm:*` alongside `mounted:*` / `existing:*`.
- **Installer & builder updates:** Added `0755` permissions and cleanup/exclusion for `post-mount.sh` and `ff_post_mount.xml`.
- Includes all `v1.0.1-alpha` hardening (cross-root `resetprop`, Magisk `update-binary`, `ff_xml.sh`, CHI cache integrity/permissions, `chi_patch.sh` fixes, `60s` `packages.list` watcher, `sepolicy` failure logging, `2770` `/data/sec` checks, and `v3.7` companion APK recognition).

### Checksums
- **Module zip:** `ExpertRAW_r8q-v1.0.2-alpha-module.zip` (`23,046` bytes)
  - SHA-256: `C0872707CDF892678F79C9ADDC607AB21522FE73284FC520FD3FD62EE6555472`
- **Companion APK (`v3.7`, recommended):** `ExpertRAW_6.0.02.8_r8q_v3.7_usm_balanced.apk` (`299,812,204` bytes)
  - SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5`
- **Companion APK (`v3.4`, previous):** `ExpertRAW_6.0.02.8_r8q_v3.4.apk` (`299,812,204` bytes)
  - SHA-256: `F4ED1B9B5BDABB10E4F554E57546C6025391EE616D9E01A50D4D6D68584E9BC8`

### Verified on / Untested
- **Verified:** `r8q` · **Raito ROM** (One UI 9.0 / Android 17 / SDK 37, `dm1q` base) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` (`post-mount.sh` verified across 4 sandboxed coexistence tests on device; real reboot with `fullaodenable` installed pending user confirmation).
- **Untested:** One UI 8.x (`SDK 36`, requires separate APK branch), Magisk *(does not execute `post-mount.sh`)*, and APatch.

### Credits
- [**rsta**](https://t.me/s20feoneui95) — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` design, maker/VA hooks, `va.r8q` shim, `MFP40` `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so` & `libarcsoft_swndfilter.so`).
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0` (Samsung signature compatibility & Disable post-processing patches).

Samsung firmware components remain the property of Samsung. This project is not affiliated with or endorsed by Samsung.

</details>
