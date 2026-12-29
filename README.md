# Expert RAW for Samsung Galaxy S20 FE 5G (r8q)

Makes Samsung Expert RAW work on the Galaxy S20 FE 5G (`r8q`) running One UI 8–9.x custom ROMs.

[![Latest release](https://img.shields.io/github/v/release/YOUR_USER/YOUR_REPO)](https://github.com/YOUR_USER/YOUR_REPO/releases)
[![License](https://img.shields.io/github/license/YOUR_USER/YOUR_REPO)](LICENSE)

---

## Requirements

- One UI 9.x custom ROM for the S20 FE 5G (`r8q`)
- Root via **KernelSU**, **BakaSU**, **ReSukiSU**, **APatch**, or **Magisk**
  - One UI 8.x, APatch, and Magisk paths are included but **untested**

> **On Raito ROM 1.0.0+?** You don't need the root module. Install the `v3.8_rootless` APK only.

---

## Install

### Raito ROM 1.0.0+ (no root module)

1. Download **`v3.8_rootless`** APK — [Pixeldrain](https://pixeldrain.com/u/qDwtZCWo)
   - SHA-256: `25E21F680062B850E7CC4256333AB59E607AE334C7B049E9FFA8905CF82B55AC`
2. Install the APK.
3. Remove any old Expert RAW root modules.
4. Keep **Disable post-processing OFF** in Expert RAW Settings.

### Other One UI 9.x ROMs (root module)

1. Download **`v3.7`** APK — [Pixeldrain](https://pixeldrain.com/u/Bu3eBTfx)
   - SHA-256: `FA092F78C02288B37A1A98B4B4623A2242CE9CEE7F754577A3FFC7DFF8875FA5`
2. Install the APK.
3. Flash the **`ExpertRAW_r8q-v1.0.3-alpha-module.zip`** from [Releases](../../releases) in your root manager.
4. Reboot.
5. Keep **Disable post-processing OFF** in Expert RAW Settings.

> **Revert:** disable or uninstall the module in your root manager and reboot.

---

## Downloads

| APK | Best for | Link | SHA-256 |
| :--- | :--- | :--- | :--- |
| **`v3.8_rootless`** *(recommended)* | Raito ROM 1.0.0+ | [Pixeldrain](https://pixeldrain.com/u/qDwtZCWo) | `25E21F68...5CF82B55AC` |
| **`v3.7`** | Root-module ROMs | [Pixeldrain](https://pixeldrain.com/u/Bu3eBTfx) | `FA092F78...DFF8875FA5` |
| **`v3.4`** | Older root-module setups | [Pixeldrain](https://pixeldrain.com/u/7aNEV9mR) | `F4ED1B9B...8584E9BC8` |

Root modules are attached to [Releases](../../releases):

| Module | Use with |
| :--- | :--- |
| `ExpertRAW_r8q-v1.0.3-alpha-module.zip` | `v3.8_rootless` on non-Raito ROMs |
| `ExpertRAW_r8q-v1.1-module.zip` | `v3.7` / `v3.4` |

> One UI 8.x requires a separate One UI 8.x APK branch.

---

## Screenshots

| Viewfinder | Labs Menu | Virtual Aperture | ND Filter | Astrophoto |
| :---: | :---: | :---: | :---: | :---: |
| ![Viewfinder](docs/screenshots/viewfinder.png) | ![Labs Menu](docs/screenshots/labs-menu.png) | ![Virtual Aperture](docs/screenshots/virtual-aperture.png) | ![ND Filter](docs/screenshots/nd-filter.png) | ![Astrophoto](docs/screenshots/astrophoto.png) |

---

## Tested On

- **Raito ROM** (One UI 9 Port for S20 FE 5G · Android 17 / SDK 37, `dm1q` base)
- **BakaSU** (`ksud 1.0.0`), SELinux Enforcing
- Working: all 4 cameras, Manual `S+ISO`, EV EXIF, ND Filter, Virtual Aperture, Astrophoto Short

**Untested:** other One UI 9.x ports, One UI 8.x (SDK 36), APatch, Magisk, US/CA variants (`SM-G781U/U1/V/W`)

---

## Technical details & troubleshooting

<details>
<summary>Click to expand</summary>

- Built-in Raito ROM support: `s20fe-oneui9` PR #8 — [link](https://github.com/YatogamiRaito/s20fe-oneui9/pull/8)
  - Sets `SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION=17.06.01` and patches `com.qti.chi.override.so` `multiFrameEv`
- Lens-switch kernel fix: `s20fe-kernel` PR #3 — [link](https://github.com/YatogamiRaito/s20fe-kernel/pull/3)
  - `3000 ms` `cam_ois` grace window; couples rear AF VCM actuator power-down to active OIS (capped at `60000 ms`)
- Keep **Disable post-processing OFF** — required on all builds

</details>

---

## Credits

- **rsta** — Original `rsta_ExpertRAW_r8q_v2.0` foundation (`sepolicy.rule`, `/data/sec` ownership design, `classes3.dex` maker/VA hooks, `va.r8q` shim, MFP40 `blackLevel` patch, `libAstrophotoWrapper`, TFLite libs, base `libva_r8q.so`, base `libarcsoft_swndfilter.so` stub)
- **ShortEnigma0** — [expertraw-morphe-patches](https://github.com/ShortEnigma0/expertraw-morphe-patches) v1.2.0 (Samsung signature compatibility & Disable post-processing patches)
- AI tools were used to assist with development and fine-tuning

---

Samsung firmware components remain the property of Samsung.  
This project is not affiliated with or endorsed by Samsung.
