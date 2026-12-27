#!/system/bin/sh
# ExpertRAW_r8q v1.0.2-alpha - installer helper
command -v ui_print >/dev/null 2>&1 || ui_print() { echo "$@"; }
command -v abort >/dev/null 2>&1 || abort() { echo "$@"; exit 1; }

ui_print "- Installing ExpertRAW_r8q v1.0.2-alpha"
ui_print "  by Gagan (gagzr) | credits: rsta (t.me/s20feoneui95), ShortEnigma0"

ABI=$(getprop ro.product.cpu.abi 2>/dev/null)
case "$ABI" in
  arm64*) ;;
  *) abort "! Requires arm64-v8a (found: ${ABI:-unknown})" ;;
esac

if [ ! -s "$MODPATH/chi_patch.sh" ] && [ ! -s "$MODPATH/files/com.qti.chi.override.patched.so" ]; then
  abort "! Missing chi_patch.sh"
fi

if [ ! -s "$MODPATH/ff_xml.sh" ]; then
  abort "! Missing ff_xml.sh"
fi

# Warn if legacy dev module ID is still installed alongside expertraw_r8q
if [ -d "/data/adb/modules/expertraw_r8q_fix" ] && [ ! -f "/data/adb/modules/expertraw_r8q_fix/remove" ]; then
  ui_print "! Notice: legacy module 'expertraw_r8q_fix' detected."
  ui_print "! Disable or remove it before rebooting to avoid duplicate mounts."
fi

# Preserve user config.prop overrides across upgrades (new or legacy ID)
for OLD_CFG in "/data/adb/modules/expertraw_r8q/config.prop" "/data/adb/modules/expertraw_r8q_fix/config.prop"; do
  if [ -f "$OLD_CFG" ] && grep -Eq '^[[:space:]]*FORCE_' "$OLD_CFG" 2>/dev/null; then
    cp -f "$OLD_CFG" "$MODPATH/config.prop"
    ui_print "- Preserved existing config.prop overrides from $(basename "$(dirname "$OLD_CFG")")"
    break
  fi
done

if command -v set_perm_recursive >/dev/null 2>&1; then
  set_perm_recursive "$MODPATH" 0 0 0755 0644
  set_perm "$MODPATH/service.sh" 0 0 0755
  set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
  set_perm "$MODPATH/post-mount.sh" 0 0 0755
  set_perm "$MODPATH/chi_patch.sh" 0 0 0755
  set_perm "$MODPATH/uninstall.sh" 0 0 0755
  set_perm "$MODPATH/customize.sh" 0 0 0755
  set_perm "$MODPATH/ff_xml.sh" 0 0 0644
else
  chmod 0755 "$MODPATH/service.sh" "$MODPATH/post-fs-data.sh" "$MODPATH/post-mount.sh" "$MODPATH/chi_patch.sh" "$MODPATH/uninstall.sh" "$MODPATH/customize.sh" 2>/dev/null
  chmod 0644 "$MODPATH/ff_xml.sh" "$MODPATH/module.prop" "$MODPATH/config.prop" "$MODPATH/sepolicy.rule" 2>/dev/null
fi

rm -rf "$MODPATH/cache"
rm -f "$MODPATH/boot.log" "$MODPATH/runtime.state" "$MODPATH/ff_floating_feature.xml" "$MODPATH/ff_post_mount.xml"
ui_print "- Pure script build (no APKs or vendor .so binaries bundled)."
ui_print "- First boot runs chi_patch.sh (~4-5s) and caches the patched HAL locally."
ui_print "- Reboot to apply."
