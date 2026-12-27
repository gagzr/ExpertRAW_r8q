#!/system/bin/sh
# ExpertRAW_r8q v1.0.0 (cross-ROM One UI 8-9.x, binary-free)
MODDIR=${0%/*}
SRC="$MODDIR/files/expertraw_r8q.apk"
DST=/data/local/tmp/expertraw_r8q.apk
LOG="$MODDIR/boot.log"
STATE="$MODDIR/runtime.state"
CFG="$MODDIR/config.prop"
PKG=com.samsung.android.app.galaxyraw

# Known APK identities (lowercase SHA-256)
OFFICIAL_SHA=3737f63abc2fb62889e8a6ae140d074eee28445f3f41058f09d6c34ea1e937f7
MORPHE_SHA=c37a0da4af6564033c71ed56db49fe01cbf54b5967879b7fdb35f42097bfe54e
R8Q_PATCHED_V34_SHA=f4ed1b9b5bdabb10e4f554e57546c6025391ee616d9e01a50d4d6d68584e9bc8
R8Q_PATCHED_V33_SHA=4994ca2a24c35a2886e1f2ea91092d97ee4ea1beda503db63f95a69bdfe1d7b9
R8Q_PATCHED_V32_SHA=d2b671c1cbc9138d59749b6eebb72bbac034a2e308243e6f89134886fa69eb52
R8Q_PATCHED_PRE_ND_SHA=7ac70e98f76c9e2870007d1b4a2ae083f6e1c31ae2027f9e0c40c6fe08dca211
BUNDLED_SHA=fb1ff63dc2f039f4839943215e0c0520efb3f8e4f532b2b54a14555b5b86e2ae

MODE=unknown
LAST_B=""
LAST_SIG=""
LAST_U=""
LAST_Z=""
CUR_SHA=""
BUNDLED_OK=0
SEC_DONE=0
SEC_WAIT_LOGGED=0

log() { echo "[$(date '+%m-%d %H:%M:%S')] $*" >> "$LOG"; }
[ -f "$LOG" ] || : > "$LOG"

sha_file() {
  [ -f "$1" ] || return 1
  sha256sum "$1" 2>/dev/null | awk '{print $1}' | tr 'A-F' 'a-f'
}

apply_policy() {
  [ -f "$MODDIR/sepolicy.rule" ] || return 0
  for K in /data/adb/ksud /data/adb/ksu/bin/ksud; do
    if [ -x "$K" ]; then
      if "$K" sepolicy apply "$MODDIR/sepolicy.rule" >/dev/null 2>&1; then
        log "sepolicy_applied"
        return 0
      fi
    fi
  done
  return 0
}

wait_boot() {
  i=0
  while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$i" -lt 300 ]; do
    sleep 2
    i=$((i + 1))
  done
}

apply_model_prop() {
  TARGET=""
  if [ -f "$STATE" ]; then
    TARGET=$(awk -F= '$1=="TARGET_MODEL" {print $2; exit}' "$STATE" 2>/dev/null)
  fi
  [ -n "$TARGET" ] || TARGET="dm1qxxx"
  val=$(getprop ro.product.product.name 2>/dev/null)
  if [ "$val" = "$TARGET" ]; then
    return 0
  fi
  for RP in /data/adb/ksu/bin/resetprop /data/adb/ksud; do
    if [ -x "$RP" ]; then
      if [ "$RP" = "/data/adb/ksud" ]; then
        "$RP" resetprop ro.product.product.name "$TARGET" >> "$LOG" 2>&1
      else
        "$RP" ro.product.product.name "$TARGET" >> "$LOG" 2>&1
      fi
      val=$(getprop ro.product.product.name 2>/dev/null)
      if [ "$val" = "$TARGET" ]; then
        log "prop_model_reapplied val=$val"
        return 0
      fi
      if [ "$RP" = "/data/adb/ksud" ]; then
        "$RP" resetprop -n ro.product.product.name "$TARGET" >> "$LOG" 2>&1
      else
        "$RP" -n ro.product.product.name "$TARGET" >> "$LOG" 2>&1
      fi
      val=$(getprop ro.product.product.name 2>/dev/null)
      if [ "$val" = "$TARGET" ]; then
        log "prop_model_reapplied_direct val=$val"
        return 0
      fi
    fi
  done
  log "prop_model_failed target=$TARGET val=${val:-empty}"
  return 1
}

verify_bundled() {
  if [ ! -s "$SRC" ]; then
    BUNDLED_OK=0
    log "bundled_absent slim_module_mode"
    return 0
  fi
  BSHA=$(sha_file "$SRC")
  if [ "$BSHA" = "$BUNDLED_SHA" ]; then
    BUNDLED_OK=1
    log "bundled_sha256_ok size=$(stat -c %s "$SRC" 2>/dev/null)"
  else
    BUNDLED_OK=0
    log "bundled_sha256_mismatch actual=${BSHA:-missing} expected=$BUNDLED_SHA"
  fi
}

sync_dst() {
  [ "$BUNDLED_OK" = "1" ] || { log "dst_sync_skipped bundled_invalid_or_absent"; return 1; }
  if [ -f "$DST" ]; then
    s1=$(stat -c %s "$SRC" 2>/dev/null)
    s2=$(stat -c %s "$DST" 2>/dev/null)
    h1=$(sha_file "$SRC")
    h2=$(sha_file "$DST")
    if [ "$s1" = "$s2" ] && [ -n "$h1" ] && [ "$h1" = "$h2" ]; then
      return 0
    fi
  fi
  TMP="$DST.tmp.$$"
  rm -f "$TMP"
  if cp "$SRC" "$TMP"; then
    chown 1000:1000 "$TMP" 2>/dev/null
    chmod 0444 "$TMP"
    chcon u:object_r:apk_data_file:s0 "$TMP" 2>/dev/null
    mv -f "$TMP" "$DST"
    log "dst_synced"
  else
    rm -f "$TMP"
    log "dst_sync_failed"
    return 1
  fi
}

pkg_path() {
  P=$(pm path "$PKG" 2>/dev/null | sed -n 's/^package://p' | head -n 1)
  if [ -z "$P" ]; then
    P=$(ls -d /data/app/~~*/${PKG}-*/base.apk /data/app/${PKG}-*/base.apk 2>/dev/null | head -n 1)
  fi
  echo "$P"
}

pkg_uid() {
  awk -v p="$PKG" '$1==p {print $2; exit}' /data/system/packages.list 2>/dev/null
}

sec_gid() {
  G=$(stat -c %g /data/sec 2>/dev/null)
  case "$G" in
    ''|0) G=$(awk -F: '$1=="vendor_secdir" {print $3; exit}' /vendor/etc/group /system/etc/group 2>/dev/null) ;;
  esac
  echo "$G"
}

fix_sec() {
  U=$(pkg_uid)
  [ -n "$U" ] || { log "sec_no_uid"; return 1; }
  G=$(sec_gid)
  [ -n "$G" ] || { log "sec_no_gid"; return 1; }
  if [ "$(getprop sys.user.0.ce_available 2>/dev/null)" != "true" ]; then
    if [ "$SEC_WAIT_LOGGED" = "0" ]; then
      log "sec_waiting_fbe uid=$U"
      SEC_WAIT_LOGGED=1
    fi
    return 1
  fi
  if ! mkdir -p /data/sec/camera/galaxyraw /data/sec/log 2>>"$LOG"; then
    log "sec_mkdir_failed uid=$U gid=$G"
    return 1
  fi
  chown -R "$U:$G" /data/sec/camera/galaxyraw 2>>"$LOG"
  chmod 2770 /data/sec/camera/galaxyraw 2>>"$LOG"
  chown "$U:$G" /data/sec/log 2>>"$LOG"
  chmod 2770 /data/sec/log 2>>"$LOG"
  OWN=$(stat -c %u /data/sec/camera/galaxyraw 2>/dev/null)
  if [ "$OWN" != "$U" ]; then
    log "sec_chown_failed uid=$U gid=$G owner=${OWN:-?}"
    return 1
  fi
  log "sec_fixed uid=$U gid=$G"
  LAST_U="$U"
  SEC_DONE=1
  SEC_WAIT_LOGGED=0
  return 0
}

detect_mode() {
  B="$1"
  MODE=unknown
  CUR_SHA=""
  SHA=$(sha_file "$B")
  if [ -z "$SHA" ]; then
    log "installed_sha_failed path=$B"
    MODE=unknown
    return 1
  fi
  CUR_SHA="$SHA"
  case "$SHA" in
    "$OFFICIAL_SHA") MODE=official ;;
    "$MORPHE_SHA") MODE=morphe ;;
    "$R8Q_PATCHED_V34_SHA") MODE=r8q_patched_v34 ;;
    "$R8Q_PATCHED_V33_SHA") MODE=r8q_patched_v33 ;;
    "$R8Q_PATCHED_V32_SHA") MODE=r8q_patched_v32 ;;
    "$R8Q_PATCHED_PRE_ND_SHA") MODE=r8q_patched_pre_nd ;;
    *) MODE=unsupported ;;
  esac
  log "installed_sha=$SHA size=$(stat -c %s "$B" 2>/dev/null) mode=$MODE"
  return 0
}

unmount_preview() {
  for Z in $(pidof zygote64 2>/dev/null) $(pidof zygote 2>/dev/null); do
    [ -d "/proc/$Z" ] || continue
    if grep -qF "$PKG" "/proc/$Z/mountinfo" 2>/dev/null; then
      grep -F "$PKG" "/proc/$Z/mountinfo" 2>/dev/null | awk '{print $5}' | sort -r | while read -r MP; do
        nsenter -t "$Z" -m umount -l "$MP" 2>/dev/null
      done
      log "legacy_mounts_removed pid=$Z"
    fi
  done
}

mount_z() {
  B="$1"
  if [ -z "$B" ] || [ ! -f "$B" ]; then
    log "pkg_missing"
    return 1
  fi
  OAT=""
  case "$B" in
    /data/app/*) OAT="$(dirname "$B")/oat/arm64" ;;
  esac
  DID=0
  for Z in $(pidof zygote64 2>/dev/null) $(pidof zygote 2>/dev/null); do
    [ -d "/proc/$Z" ] || continue
    if ! awk '$5=="/data" { if ($0 ~ / shared:/) bad=1; found=1 } END { exit (found && !bad) ? 0 : 1 }' "/proc/$Z/mountinfo" 2>/dev/null; then
      log "zygote_${Z}_unsafe_or_missing_data"
      continue
    fi
    if grep -qF "$B" "/proc/$Z/mountinfo" 2>/dev/null; then
      continue
    fi
    if [ -n "$OAT" ]; then
      nsenter -t "$Z" -m sh -c "umount -l '$OAT' 2>/dev/null; umount -l '$B' 2>/dev/null; mkdir -p '$OAT'; mount --bind '$DST' '$B' && mount -o remount,bind,ro '$B' 2>/dev/null; mount -t tmpfs tmpfs '$OAT' 2>/dev/null" 2>>"$LOG"
    else
      nsenter -t "$Z" -m sh -c "umount -l '$B' 2>/dev/null; mount --bind '$DST' '$B' && mount -o remount,bind,ro '$B' 2>/dev/null" 2>>"$LOG"
    fi
    DID=1
  done
  if [ "$DID" = "1" ]; then
    P=$(pidof "$PKG" 2>/dev/null)
    [ -n "$P" ] && kill -9 $P 2>/dev/null
    log "mounted B=$B OAT=$OAT"
  fi
  return 0
}

handle_installed() {
  B=$(pkg_path)
  if [ -z "$B" ] || [ ! -f "$B" ]; then
    log "pkg_missing"
    LAST_B=""
    LAST_SIG=""
    MODE=unknown
    return 1
  fi
  sig=$(stat -c '%s:%Y' "$B" 2>/dev/null)
  if [ "$B" = "$LAST_B" ] && [ "$sig" = "$LAST_SIG" ] && [ "$MODE" != "unknown" ]; then
    return 0
  fi
  LAST_B="$B"
  LAST_SIG="$sig"
  if ! detect_mode "$B"; then
    log "overlay_aborted sha_unreadable"
    return 1
  fi
  case "$MODE" in
    official)
      log "installed_sha256_ok identity=official"
      if [ "$BUNDLED_OK" = "1" ]; then
        sync_dst && mount_z "$B"
      else
        log "overlay_skipped slim_module_install_companion_apk"
      fi
      ;;
    morphe)
      log "installed_sha256_ok identity=morphe_patches_1.2.0"
      log "overlay_skipped mode=morphe_runtime_only"
      unmount_preview
      ;;
    r8q_patched_v34|r8q_patched_v33|r8q_patched_v32|r8q_patched_pre_nd)
      log "installed_sha256_ok identity=$MODE"
      log "overlay_skipped mode=r8q_patched_native"
      CUR_SDK=$(getprop ro.build.version.sdk 2>/dev/null)
      case "$CUR_SDK" in ''|*[!0-9]*) CUR_SDK=0 ;; esac
      if [ "$CUR_SDK" -gt 0 ] && [ "$CUR_SDK" -lt 37 ]; then
        log "apk_branch_warn rom_sdk=$CUR_SDK apk_minsdk=37 use_oneui8_apk_branch"
      fi
      CUR_M=$(getprop ro.product.product.name 2>/dev/null)
      case "$CUR_M" in
        *dm1q*) ;;
        *) log "model_note=r8q_apk_targets_dm1q_feature_xml current=${CUR_M:-empty} set_FORCE_MODEL_dm1qxxx_if_needed" ;;
      esac
      unmount_preview
      ;;
    *)
      log "installed_sha256_mismatch actual=$CUR_SHA expected_v34=$R8Q_PATCHED_V34_SHA expected_v33=$R8Q_PATCHED_V33_SHA expected_v32=$R8Q_PATCHED_V32_SHA expected_official=$OFFICIAL_SHA expected_morphe=$MORPHE_SHA"
      log "overlay_aborted unknown_installed_apk"
      unmount_preview
      ;;
  esac
  fix_sec
  return 0
}

apply_policy
wait_boot
apply_model_prop
verify_bundled
log "boot_ok version=v1.0.0"

handle_installed
LAST_Z=$(pidof zygote64 2>/dev/null | awk '{print $1}')

while true; do
  sleep 15
  [ -d "$MODDIR" ] || exit 0
  [ -f "$MODDIR/remove" ] && exit 0
  Z=$(pidof zygote64 2>/dev/null | awk '{print $1}')
  B=$(pkg_path)
  U=$(pkg_uid)
  if [ -n "$U" ] && { [ "$U" != "$LAST_U" ] || [ "$SEC_DONE" != "1" ]; }; then
    fix_sec
  fi
  SIG=""
  [ -n "$B" ] && SIG=$(stat -c '%s:%Y' "$B" 2>/dev/null)
  if [ "$B" != "$LAST_B" ] || [ "$SIG" != "$LAST_SIG" ]; then
    handle_installed
  fi
  if [ "$MODE" = "official" ] && [ "$BUNDLED_OK" = "1" ] && [ -n "$Z" ]; then
    if [ "$Z" != "$LAST_Z" ]; then
      sleep 1
      mount_z "$B"
      LAST_Z=$(pidof zygote64 2>/dev/null | awk '{print $1}')
    fi
  fi
done
