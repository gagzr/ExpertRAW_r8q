# Changelog

## v1.0.1-alpha — 2026-12-27
- **Magisk / APatch `resetprop` fix:** Auto-detect `resetprop` across KernelSU, BakaSU, ReSukiSU, APatch, `/system/bin`, `/sbin`, `PATH`, `magisk resetprop`, and `ksud resetprop` instead of hardcoding `/data/adb/ksu/bin/resetprop`.
- **Existing `GALAXYRAW_PLATFORM_VERSION` fix:** Replace existing tags whose minor component doesn't match the target branch (e.g. `17.05.01` / `17.07.01` → `17.06.01`), or exact mismatch when `FORCE_PLATFORM_VERSION` is set, with single-tag count & value verification before bind-mounting.
- **Diagnostics & SELinux:** Added root-manager detection (`ksu`/`apatch`/`magisk`), `magiskpolicy --live --apply` fallback, post-boot `floating_feature.xml` overwrite check, and installed APK `versionName` + `ro.product.vendor.*` / `ro.unica.version` logging in `boot.log`.

## v1.0.0 — 2026-12-27
- Initial binary-free release of **ExpertRAW_r8q** for Galaxy S20 FE 5G (`r8q`, One UI 8–9.x).
- Dynamic model spoof, pre-zygote `GALAXYRAW_PLATFORM_VERSION` mount, `chi_patch.sh` dynamic ARM64 ELF `multiFrameEv` patcher with SHA-256 cache, APK SHA-256 verification, FBE-aware `/data/sec` setup, and `config.prop` overrides.
