# Changelog

## v1.0.2 — 2026-12-28
Promotes `v1.0.1-alpha` and `v1.0.2-alpha` to stable after cold-boot verification on `r8q` (Raito ROM, BakaSU) and user confirmation of `fullaodenable` coexistence.
- **Automatic `floating_feature.xml` coexistence (`post-mount.sh`)** + `service.sh` `mounted_pm:*` validation.
- **Companion APK `v3.7` support** (`R8Q_PATCHED_V37_SHA`): front `IMX616` 16-frame stacking + uniform `3.0 / 1.5` `USM_EXT_ExpertRaw_Default` sharpening (preserving `rsta`'s `MFP40` `blackLevel=0` patch).
- **Cross-ROM / root hardening:** cross-root `resetprop`, Magisk `update-binary`, shared `ff_xml.sh` parser/rewriter, hardened CHI cache (`0755`, patcher-keyed, SHA-verified), `FORCE_CHI_PATCH=known_only`, `chi_patch.sh` ring-buffer/bounds/ELF validation, lighter `60s` `packages.list` watcher, `sepolicy` failure logging, and `UID:GID:2770` `/data/sec` checks.

## v1.0.2-alpha — 2026-12-28
- **`floating_feature.xml` coexistence (`post-mount.sh`):** Added a KernelSU / BakaSU / ReSukiSU / APatch `post-mount.sh` safeguard that runs after all modules' `post-fs-data.sh` and magic-mount overlays, before zygote. If another module (e.g. `fullaodenable`) replaced or hid `/system/etc/floating_feature.xml`, it re-injects `GALAXYRAW_PLATFORM_VERSION` into the *current* file (preserving the other module's changes such as Full AOD flags), bind-mounts `ff_post_mount.xml`, updates `FF_STATE=mounted_pm:<val>`, and is validated by `service.sh` `check_ff_after_boot()`.
- Updated `customize.sh` permissions/cleanup and `scripts/build_module.py` exclusion for `ff_post_mount.xml`.

## v1.0.1-alpha — 2026-12-27 (updated 2026-12-28)
- **Companion APK `v3.7` recognition (`service.sh`):** Added `R8Q_PATCHED_V37_SHA` (`fa092f78c02288b37a1a98b4b4623a2242ce9cee7f754577a3ffc7dff8875fa5`) alongside `v3.4`–`v3.2`/`pre_nd`. The `v3.7` build removes the `CamCapability.c == "1"` single-frame block in `ExpertRawPhotoMaker.isSingleFrameCondition()` (enabling 16-frame stacking on front `IMX616`; `r8q`'s front AEC HAL still fires all 16 frames at `EV 0` without `-4/-2` bracketing) and balances `USM_EXT_ExpertRaw_Default` uniformly to `3.0 / 1.5` across center, corners, and all ISO `0–2500` entries (replacing the `4.0–6.0 / 3.0` default fallback shared by `IMX555_r8q`, `IMX616`, and `HI847`).
- **Cross-root `resetprop` & Magisk installer:** Added quoted `run_resetprop` supporting KernelSU, BakaSU, ReSukiSU, APatch, `/system/bin`, `/sbin`, `PATH`, `magisk resetprop`, and `ksud resetprop`, plus `META-INF/com/google/android/update-binary` for Magisk v20.4+ flashing.
- **Hardened `GALAXYRAW_PLATFORM_VERSION` handling:** Shared `module/ff_xml.sh` parser/rewriter validates existing values (minor component or exact `FORCE_PLATFORM_VERSION`), strips XML comments, rejects unclosed tags/comments, handles whitespace/`<KEY/>`/multi-line/duplicates, preserves same-line XML, and fixes `check_ff_after_boot()` to only compare `mounted:*` / `existing:*` states.
- **CHI cache security & patcher fixes:** Tightened `cache/` to `0755` (`umask 022`), cleared stale cache on upgrade, keyed cache filename by stock SHA + `chi_patch.sh` SHA prefix, verified cached `.so` SHA-256 (and known `58c80230...` output SHA) before mounting, added `FORCE_CHI_PATCH=known_only`, enlarged `chi_patch.sh` history ring buffer (`64 → 128`), fixed already-patched branch-target upper bound (`tx_fs + 16 → ALIGN16 + 16`), and added post-patch ELF header + hook word verification.
- **Lighter & more honest `service.sh`:** Removed dead zygote-namespace APK overlay code (`sync_dst` / `mount_z`), replaced `15s` `pm path` loop with `60s` `packages.list`/`stat` check (plus fast 2s initial FBE retry window), logged `sepolicy` apply failures with count, verified UID+GID+`2770` on both `/data/sec/camera/galaxyraw` and `/data/sec/log` with deduplicated error logs, marked official/Morphe APKs as `installed_apk_unsupported` without companion `r8q` patches, and added `ff_xml.sh` validation in `customize.sh`.
- **Accurate scope docs:** Clarified verified (One UI 9.0 / SDK 37, KernelSU-family) vs untested (One UI 8.x, Magisk, APatch) status in `module.prop` and `README.md`.

## v1.0.0 — 2026-12-27
- Initial binary-free release of **ExpertRAW_r8q** for Galaxy S20 FE 5G (`r8q`, One UI 8–9.x).
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` mount, `chi_patch.sh` dynamic ARM64 ELF `multiFrameEv` patcher with SHA-256 cache, APK SHA-256 verification, FBE-aware `/data/sec` setup, and `config.prop` overrides.
