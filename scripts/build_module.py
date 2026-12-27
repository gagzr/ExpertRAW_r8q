#!/usr/bin/env python3
"""Reproducible builder for ExpertRAW_r8q KernelSU/Magisk module zip.

Enforces LF line endings, POSIX permissions, and a strict ban on proprietary
binaries (.apk/.so/.dex/.jar/.keystore/.idsig).
"""

import hashlib
import os
import re
import sys
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD_DIR = os.path.join(ROOT, "module")
README = os.path.join(ROOT, "README.md")
DIST_DIR = os.path.join(ROOT, "dist")

BANNED_EXT = (".apk", ".apkm", ".xapk", ".so", ".dex", ".jar", ".keystore", ".jks", ".idsig")
TEXT_EXT = (".sh", ".prop", ".rule", ".md")


def read_version() -> str:
    prop = os.path.join(MOD_DIR, "module.prop")
    with open(prop, "r", encoding="utf-8") as f:
        for line in f:
            m = re.match(r"^version=(.+)$", line.strip())
            if m:
                return m.group(1)
    raise RuntimeError("version= not found in module/module.prop")


def normalize_lf(data: bytes) -> bytes:
    return data.replace(b"\r\n", b"\n").replace(b"\r", b"\n")


def main() -> int:
    ver = sys.argv[1] if len(sys.argv) > 1 else read_version()
    os.makedirs(DIST_DIR, exist_ok=True)
    zip_name = f"ExpertRAW_r8q-{ver}-module.zip"
    out_zip = os.path.join(DIST_DIR, zip_name)

    # Fixed timestamp for deterministic zip output
    fixed_dt = (2026, 12, 27, 0, 0, 0)

    entries = []
    for dp, _, fns in os.walk(MOD_DIR):
        for fn in sorted(fns):
            if fn.lower().endswith(BANNED_EXT):
                raise RuntimeError(f"Refusing to bundle banned binary: {fn}")
            if fn in ("boot.log", "runtime.state", "ff_floating_feature.xml", "ff_post_mount.xml"):
                continue
            full = os.path.join(dp, fn)
            arc = os.path.relpath(full, MOD_DIR).replace("\\", "/")
            entries.append((arc, full))
    entries.sort(key=lambda x: x[0])

    with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for arc, full in entries:
            with open(full, "rb") as f:
                raw = f.read()
            if arc.endswith(TEXT_EXT) or arc.endswith("updater-script") or arc.endswith("update-binary"):
                raw = normalize_lf(raw)
            zi = zipfile.ZipInfo(arc, date_time=fixed_dt)
            zi.compress_type = zipfile.ZIP_DEFLATED
            is_exec = (arc.endswith(".sh") and arc != "ff_xml.sh") or arc.endswith("update-binary")
            zi.external_attr = (0o755 if is_exec else 0o644) << 16
            z.writestr(zi, raw)

        with open(README, "rb") as f:
            rdata = normalize_lf(f.read())
        zi = zipfile.ZipInfo("README.md", date_time=fixed_dt)
        zi.compress_type = zipfile.ZIP_DEFLATED
        zi.external_attr = 0o644 << 16
        z.writestr(zi, rdata)

    with open(out_zip, "rb") as f:
        digest = hashlib.sha256(f.read()).hexdigest()
    sz = os.path.getsize(out_zip)

    sums_path = os.path.join(DIST_DIR, "SHA256SUMS.txt")
    with open(sums_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(f"{digest}  {zip_name}\n")

    print(f"Built {out_zip}: {sz:,} bytes ({sz/1024:.2f} KB)")
    print(f"SHA256: {digest.upper()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
