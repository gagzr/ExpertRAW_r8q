**ExpertRAW_r8q `v1.0.3-alpha` (Pre-release)** — adds **`v3.8_rootless`** companion APK recognition and documents the two upstream **Raito ROM (`r8q`)** PRs for **rootless ROM-baked support** and **seamless lens switching** (reduced `1× ↔ 3×` mechanical click/clank).

> **Note:** No rootless ROM release ships these changes yet until upstream merges the PRs below. Users on current ROM releases should keep using this module (or the previous stable `v1.0.2`).

### What's New
- **Companion APK `v3.8_rootless` support (`service.sh`):**
  - Recognizes `R8Q_PATCHED_V38_ROOTLESS_SHA` (`25E21F680062B850E7CC4256333AB59E607AE334C7B049E9FFA8905CF82B55AC`, `299,812,204` bytes).
  - Replaces `"ro.product.product.name"` with `"ro.product.system.name"` in `Ly4/e;->f` (`classes3.dex`, contiguous 77,874-string shift verified) so `s20fe-oneui9`'s `/product/etc/build.prop` (`r8qxx`) stays untouched while loading `dm1q` features natively from `/system/build.prop`.
  - Suppresses the `model_note` warning when `v3.8_rootless` is installed.
  - **Download:** [ExpertRAW_6.0.02.8_r8q_v3.8_rootless (Pixeldrain)](https://pixeldrain.com/u/qDwtZCWo) · *`v3.7` ([Pixeldrain](https://pixeldrain.com/u/Bu3eBTfx)) and `v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) remain supported.*
- **Upstream Rootless ROM Plumbing (`YatogamiRaito/s20fe-oneui9` PR #8):**
  - PR: https://github.com/YatogamiRaito/s20fe-oneui9/pull/8
  - Sets `SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION=17.06.01` in `target/r8q/sff.sh` and runs `target/r8q/patches/camera/patch_chi_mfev.py` at build time in `customize.sh` right after the `UsecaseCameraX::SubmitOfflineRequest` patch.
  - Once merged, users only need to sideload `v3.8_rootless` — **no KernelSU/Magisk module required**.
  - Live-verified on `SM-G781B` with `expertraw_r8q` disabled (no `resetprop`, no `sepolicy.rule`, no `service.sh`, no `/data/sec/camera/galaxyraw` or `/data/sec/log`, zero `galaxyraw`/`sec_data_file` AVC denials, normal DNG+JPG capture).
- **Seamless Lens Switching — Kernel Fix (`YatogamiRaito/s20fe-kernel` PR #3):**
  - PR: https://github.com/YatogamiRaito/s20fe-kernel/pull/3
  - Adds a `3000 ms` `cam_ois` power-down grace window (`cam_ois_is_active()`) and couples `qcom,actuator0` / `qcom,actuator2` AF VCM power-down to active rear OIS (with a `60000 ms` hard idle cap).
  - Substantially reduces the harsh mechanical click/clank when apps like Expert RAW / GCam / Open Camera switch physical camera IDs (`0 ↔ 52`, `1× ↔ 3×`).
  - *Note: live-verified on `SM-G781B` (`CONFIG_SAMSUNG_OIS_MCU_STM32=y`). `cam_ois` alone did not change the sound; coupling `cam_actuator` fixed the main culprit. `CONFIG_SAMSUNG_OIS_RUMBA_S4` and US/CA boards (`SM-G781U/U1/V/W`) were not tested.*

### How to Install
- **Step 1: Install the Expert RAW companion APK** — **Recommended `v3.8_rootless`:** [ExpertRAW_6.0.02.8_r8q_v3.8_rootless (Pixeldrain)](https://pixeldrain.com/u/qDwtZCWo) · *`v3.7` ([Pixeldrain](https://pixeldrain.com/u/Bu3eBTfx)) and `v3.4` ([Pixeldrain](https://pixeldrain.com/u/7aNEV9mR)) remain supported.*
  - Keep **Disable post-processing OFF** in Expert RAW Settings.
- **Step 2: Flash `ExpertRAW_r8q-v1.0.3-alpha-module.zip`** in KernelSU / BakaSU / ReSukiSU / APatch / Magisk *(until `s20fe-oneui9` PR #8 ships in the ROM)*.
- **Step 3: Reboot.**

### Checksums
- **Module zip:** `ExpertRAW_r8q-v1.0.3-alpha-module.zip` (`23,950` bytes)
  - SHA-256: `39A8B4314402E2D5E0C1A715511EBD9FDBA2405705139E7488A2462FCF8DDD67`
- **Companion APK (`v3.8_rootless`):** `ExpertRAW_6.0.02.8_r8q_v3.8_rootless.apk` (`299,812,204` bytes)
  - SHA-256: `25E21F680062B850E7CC4256333AB59E607AE334C7B049E9FFA8905CF82B55AC`
- **Companion APK (`v3.7`):** `ExpertRAW_6.0.02.8_r8q_v3.7_usm_balanced.apk` (`299,812,204` bytes)
  - SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5`

### Verified on / Untested
- **Verified:** `SM-G781B` (`r8q`, EUR) · **Raito ROM** (`2026.12.23-2`, One UI 9.0 / Android 17 / SDK 37) · BakaSU (`ksud 1.0.0`) · SELinux `Enforcing` · `s20fe-kernel` PR #3 v2 kernel + `s20fe-oneui9` PR #8 simulation with `v3.8_rootless`.
- **Untested:** Full module flash of `v1.0.3-alpha` zip itself on-device *(script changes are version bumps + `R8Q_PATCHED_V38_ROOTLESS_SHA` recognition, syntax-checked with `/bin/sh -n`)*; One UI 8.x (`SDK 36`), Magisk, APatch, `CONFIG_SAMSUNG_OIS_RUMBA_S4`, and US/CA variants.

### Credits
- [**rsta**](https://t.me/s20feoneui95) — Original `rsta_ExpertRAW_r8q_v2.0` foundation.
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) `v1.2.0`.

Samsung firmware components remain the property of Samsung. This project is not affiliated with or endorsed by Samsung.
