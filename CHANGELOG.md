# Changelog

## v1.0.1-alpha — 2026-12-27
- **Cross-root `resetprop` & Magisk installer:** Added quoted `run_resetprop` supporting KernelSU, BakaSU, ReSukiSU, APatch, `/system/bin`, `/sbin`, `PATH`, `magisk resetprop`, and `ksud resetprop`, plus `META-INF/com/google/android/update-binary` for Magisk v20.4+ flashing.
- **Hardened `GALAXYRAW_PLATFORM_VERSION` handling:** Shared `module/ff_xml.sh` parser/rewriter validates existing values (minor component or exact `FORCE_PLATFORM_VERSION`), strips XML comments, rejects unclosed tags/comments, handles whitespace/`<KEY/>`/multi-line/duplicates, preserves same-line XML, and fixes `check_ff_after_boot()` to only compare `mounted:*` / `existing:*` states.
- **CHI cache security & patcher fixes:** Tightened `cache/` to `0755` (`umask 022`), cleared stale cache on upgrade, keyed cache filename by stock SHA + `chi_patch.sh` SHA prefix, verified cached `.so` SHA-256 (and known `58c80230...` output SHA) before mounting, added `FORCE_CHI_PATCH=known_only`, enlarged `chi_patch.sh` history ring buffer (`64 → 128`), fixed already-patched branch-target upper bound (`tx_fs + 16 → ALIGN16 + 16`), and added post-patch ELF header + hook word verification.
- **Lighter & more honest `service.sh`:** Removed dead zygote-namespace APK overlay code (`sync_dst` / `mount_z`), replaced `15s` `pm path` loop with `60s` `packages.list`/`stat` check (plus fast 2s initial FBE retry window), logged `sepolicy` apply failures with count, verified UID+GID+`2770` on both `/data/sec/camera/galaxyraw` and `/data/sec/log` with deduplicated error logs, marked official/Morphe APKs as `installed_apk_unsupported` without companion `r8q` patches, and added `ff_xml.sh` validation in `customize.sh`.
- **Accurate scope docs:** Clarified verified (One UI 9.0 / SDK 37, KernelSU-family) vs untested (One UI 8.x, Magisk, APatch) status in `module.prop` and `README.md`.

## v1.0.0 — 2026-12-27
- Initial binary-free release of **ExpertRAW_r8q** for Galaxy S20 FE 5G (`r8q`, One UI 8–9.x).
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` mount, `chi_patch.sh` dynamic ARM64 ELF `multiFrameEv` patcher with SHA-256 cache, APK SHA-256 verification, FBE-aware `/data/sec` setup, and `config.prop` overrides.
