#!/system/bin/sh
# ExpertRAW_r8q - post-mount safeguard (KernelSU / BakaSU / ReSukiSU / APatch).
# Runs after all modules' post-fs-data.sh and magic-mount overlays, before zygote.
# If another module (e.g. fullaodenable) replaced /system/etc/floating_feature.xml
# after our post-fs-data.sh mount, re-inject $FF_KEY into the *current* file so
# both modules' changes coexist cleanly.
umask 022
MODDIR=${0%/*}
LOG="$MODDIR/boot.log"
STATE="$MODDIR/runtime.state"
FF_KEY=SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION
FF_SRC=/system/etc/floating_feature.xml
FF_PM_OUT="$MODDIR/ff_post_mount.xml"

log() { echo "[$(date '+%m-%d %H:%M:%S')] $*" >> "$LOG"; }
[ -f "$MODDIR/ff_xml.sh" ] || exit 0
[ -f "$STATE" ] || exit 0
[ -f "$FF_SRC" ] || exit 0

. "$MODDIR/ff_xml.sh"

state_get() {
  awk -F= -v k="$1" '$1==k { sub(/^[^=]*=/, ""); print; exit }' "$STATE" 2>/dev/null
}

update_state_ff() {
  ST_TMP="$STATE.tmp.$$"
  awk -v v="$1" '
    BEGIN { found=0 }
    /^FF_STATE=/ { print "FF_STATE=" v; found=1; next }
    { print }
    END { if (!found) print "FF_STATE=" v }
  ' "$STATE" > "$ST_TMP" 2>/dev/null && mv -f "$ST_TMP" "$STATE" && chmod 0644 "$STATE" 2>/dev/null || rm -f "$ST_TMP"
}

FF_VAL=$(state_get FF_VAL)
ROM_BRANCH=$(state_get ROM_BRANCH)
FF_STATE=$(state_get FF_STATE)

[ -n "$FF_VAL" ] || exit 0

CUR_INFO=$(inspect_ff "$FF_SRC")
INS_RC=$?
CUR_CNT=0
CUR_FF=""
if [ "$INS_RC" -eq 0 ] && [ -n "$CUR_INFO" ]; then
  CUR_CNT=$(echo "$CUR_INFO" | awk -F'\t' '{print $1}')
  CUR_FF=$(echo "$CUR_INFO" | awk -F'\t' '{print $2}')
fi

WANT_MINOR=$(echo "$FF_VAL" | awk -F. '{print $2}')
CUR_MINOR=$(echo "$CUR_FF" | awk -F. '{print $2}')
NEEDS_REMOUNT=1
if [ "$INS_RC" -eq 0 ] && [ "$CUR_CNT" = "1" ]; then
  if [ "$ROM_BRANCH" = "override" ]; then
    [ "$CUR_FF" = "$FF_VAL" ] && NEEDS_REMOUNT=0
  elif [ -n "$CUR_FF" ] && [ -n "$WANT_MINOR" ] && [ "$CUR_MINOR" = "$WANT_MINOR" ]; then
    NEEDS_REMOUNT=0
  fi
fi

if [ "$NEEDS_REMOUNT" = "0" ]; then
  log "ff_post_mount_ok val=$CUR_FF state=${FF_STATE:-unknown}"
  exit 0
fi

# Another module replaced or hid floating_feature.xml (or post-fs-data failed).
# Build a fresh merged copy from the current /system/etc/floating_feature.xml so
# other modules' edits (e.g. Full AOD flags) are preserved.
log "ff_post_mount_needed prev_state=${FF_STATE:-unknown} cur_rc=$INS_RC cur_cnt=${CUR_CNT:-0} cur=${CUR_FF:-absent} want=$FF_VAL"
TMP="$FF_PM_OUT.tmp.$$"
rm -f "$TMP"
if ! rewrite_ff "$FF_SRC" "$FF_VAL" > "$TMP" 2>>"$LOG"; then
  log "ff_post_mount_inject_failed"
  rm -f "$TMP"
  exit 0
fi

NEW_INFO=$(inspect_ff "$TMP")
FF_CNT=$(echo "$NEW_INFO" | awk -F'\t' '{print $1}')
NEW_FF=$(echo "$NEW_INFO" | awk -F'\t' '{print $2}')
if [ "$FF_CNT" != "1" ] || [ "$NEW_FF" != "$FF_VAL" ]; then
  log "ff_post_mount_inject_verify_failed count=${FF_CNT:-0} val=${NEW_FF:-empty} expected=$FF_VAL"
  rm -f "$TMP"
  exit 0
fi

chown 0:0 "$TMP" 2>/dev/null
chmod 0644 "$TMP"
chcon u:object_r:system_file:s0 "$TMP" 2>>"$LOG" || log "ff_post_mount_chcon_failed"
mv -f "$TMP" "$FF_PM_OUT"

if mount --bind "$FF_PM_OUT" "$FF_SRC" 2>>"$LOG"; then
  V_INFO=$(inspect_ff "$FF_SRC")
  V_CNT=$(echo "$V_INFO" | awk -F'\t' '{print $1}')
  V_FF=$(echo "$V_INFO" | awk -F'\t' '{print $2}')
  if [ "$V_CNT" = "1" ] && [ "$V_FF" = "$FF_VAL" ]; then
    update_state_ff "mounted_pm:$FF_VAL"
    log "ff_post_mount_remounted pv=$FF_VAL prev=${CUR_FF:-absent} prev_cnt=${CUR_CNT:-0}"
  else
    log "ff_post_mount_verify_failed count=${V_CNT:-0} actual=${V_FF:-empty} expected=$FF_VAL"
  fi
else
  log "ff_post_mount_failed"
fi
