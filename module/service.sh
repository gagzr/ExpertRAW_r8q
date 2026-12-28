#!/system/bin/sh
# ExpertRAW_r8q v1.0.3-alpha (cross-ROM, binary-free)
umask 022
MODDIR=${0%/*}
LOG="$MODDIR/boot.log"
STATE="$MODDIR/runtime.state"
FF_KEY=SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION
PKG=com.samsung.android.app.galaxyraw

# Known APK identities (lowercase SHA-256)
OFFICIAL_SHA=3737f63abc2fb62889e8a6ae140d074eee28445f3f41058f09d6c34ea1e937f7
MORPHE_SHA=c37a0da4af6564033c71ed56db49fe01cbf54b5967879b7fdb35f42097bfe54e
R8Q_PATCHED_V38_ROOTLESS_SHA=25e21f680062b850e7cc4256333ab59e607ae334c7b049e9ffa8905cf82b55ac
R8Q_PATCHED_V37_SHA=fa092f78c02288b37a1a98b4b4623a2242ce9cee7f754577a3ffc7dff8875fa5
R8Q_PATCHED_V34_SHA=f4ed1b9b5bdabb10e4f554e57546c6025391ee616d9e01a50d4d6d68584e9bc8
R8Q_PATCHED_V33_SHA=4994ca2a24c35a2886e1f2ea91092d97ee4ea1beda503db63f95a69bdfe1d7b9
R8Q_PATCHED_V32_SHA=d2b671c1cbc9138d59749b6eebb72bbac034a2e308243e6f89134886fa69eb52
R8Q_PATCHED_PRE_ND_SHA=7ac70e98f76c9e2870007d1b4a2ae083f6e1c31ae2027f9e0c40c6fe08dca211

MODE=unknown
LAST_B=""
LAST_SIG=""
LAST_U=""
CUR_SHA=""
SEC_DONE=0
SEC_WAIT_LOGGED=0
LAST_SEC_ERR=""
POLICY_FAIL=0

log() { echo "[$(date '+%m-%d %H:%M:%S')] $*" >> "$LOG"; }
[ -f "$LOG" ] || : > "$LOG"

sha_file() {
  [ -f "$1" ] || return 1
  sha256sum "$1" 2>/dev/null | awk '{print $1}' | tr 'A-F' 'a-f'
}

detect_root_mgr() {
  if [ -x /data/adb/ksud ] || [ -x /data/adb/ksu/bin/ksud ]; then
    echo "ksu"
  elif [ -x /data/adb/ap/bin/apd ] || [ -x /data/adb/apd ]; then
    echo "apatch"
  elif [ -x /data/adb/magisk/magisk ] || [ -x /data/adb/magisk/magisk64 ] || command -v magisk >/dev/null 2>&1; then
    echo "magisk"
  else
    echo "unknown"
  fi
}

RP_BIN=""
RP_SUB=""

find_resetprop() {
  RP_BIN=""
  RP_SUB=""
  for RP_CAND in /data/adb/ksu/bin/resetprop /data/adb/ap/bin/resetprop /system/bin/resetprop /sbin/resetprop; do
    if [ -x "$RP_CAND" ]; then
      RP_BIN="$RP_CAND"
      return 0
    fi
  done
  RP_CMD=$(command -v resetprop 2>/dev/null)
  if [ -n "$RP_CMD" ] && [ -x "$RP_CMD" ]; then
    RP_BIN="$RP_CMD"
    return 0
  fi
  for M_CAND in /data/adb/magisk/magisk /data/adb/magisk/magisk64; do
    if [ -x "$M_CAND" ]; then
      RP_BIN="$M_CAND"
      RP_SUB="resetprop"
      return 0
    fi
  done
  M_CMD=$(command -v magisk 2>/dev/null)
  if [ -n "$M_CMD" ] && [ -x "$M_CMD" ]; then
    RP_BIN="$M_CMD"
    RP_SUB="resetprop"
    return 0
  fi
  for K_CAND in /data/adb/ksud /data/adb/ksu/bin/ksud; do
    if [ -x "$K_CAND" ]; then
      RP_BIN="$K_CAND"
      RP_SUB="resetprop"
      return 0
    fi
  done
  return 1
}

run_resetprop() {
  if [ -n "$RP_SUB" ]; then
    "$RP_BIN" "$RP_SUB" "$@"
  else
    "$RP_BIN" "$@"
  fi
}

apply_policy() {
  [ -f "$MODDIR/sepolicy.rule" ] || return 0
  TRIED=0
  for K in /data/adb/ksud /data/adb/ksu/bin/ksud; do
    if [ -x "$K" ]; then
      TRIED=1
      PERR=$("$K" sepolicy apply "$MODDIR/sepolicy.rule" 2>&1)
      PRC=$?
      if [ "$PRC" -eq 0 ]; then
        log "sepolicy_applied via=$K"
        return 0
      fi
      POLICY_FAIL=$((POLICY_FAIL + 1))
      log "sepolicy_apply_failed via=$K rc=$PRC count=$POLICY_FAIL err=${PERR:-none}"
    fi
  done
  MP=$(command -v magiskpolicy 2>/dev/null)
  if [ -n "$MP" ] && [ -x "$MP" ]; then
    TRIED=1
    PERR=$("$MP" --live --apply "$MODDIR/sepolicy.rule" 2>&1)
    PRC=$?
    if [ "$PRC" -eq 0 ]; then
      log "sepolicy_applied via=$MP"
      return 0
    fi
    POLICY_FAIL=$((POLICY_FAIL + 1))
    log "sepolicy_apply_failed via=$MP rc=$PRC count=$POLICY_FAIL err=${PERR:-none}"
  fi
  if [ "$TRIED" = "0" ]; then
    log "sepolicy_manager_handled mgr=$(detect_root_mgr)"
    return 0
  fi
  return 1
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
  if find_resetprop; then
    RP_DESC="$RP_BIN${RP_SUB:+ $RP_SUB}"
    run_resetprop ro.product.product.name "$TARGET" >> "$LOG" 2>&1
    val=$(getprop ro.product.product.name 2>/dev/null)
    if [ "$val" = "$TARGET" ]; then
      log "prop_model_reapplied rp=$RP_DESC val=$val"
      return 0
    fi
    run_resetprop -n ro.product.product.name "$TARGET" >> "$LOG" 2>&1
    val=$(getprop ro.product.product.name 2>/dev/null)
    if [ "$val" = "$TARGET" ]; then
      log "prop_model_reapplied_direct rp=$RP_DESC val=$val"
      return 0
    fi
  fi
  log "prop_model_failed mgr=$(detect_root_mgr) target=$TARGET val=${val:-empty}"
  return 1
}

check_ff_after_boot() {
  FF_ST=""
  if [ -f "$STATE" ]; then
    FF_ST=$(awk -F= '$1=="FF_STATE" {print $2; exit}' "$STATE" 2>/dev/null)
  fi
  . "$MODDIR/ff_xml.sh"
  NOW_INFO=$(inspect_ff /system/etc/floating_feature.xml)
  INS_RC=$?
  NOW_CNT=0
  NOW_FF=""
  if [ "$INS_RC" -eq 0 ] && [ -n "$NOW_INFO" ]; then
    NOW_CNT=$(echo "$NOW_INFO" | awk -F'\t' '{print $1}')
    NOW_FF=$(echo "$NOW_INFO" | awk -F'\t' '{print $2}')
  fi
  EXPECT_FF=""
  case "$FF_ST" in
    mounted:*)    EXPECT_FF="${FF_ST#mounted:}" ;;
    mounted_pm:*) EXPECT_FF="${FF_ST#mounted_pm:}" ;;
    existing:*)   EXPECT_FF="${FF_ST#existing:}" ;;
    *)
      log "ff_boot_check state=${FF_ST:-unknown} cnt=${NOW_CNT:-0} val=${NOW_FF:-missing}"
      return 0
      ;;
  esac
  if [ "$INS_RC" -ne 0 ]; then
    log "ff_overwritten_after_pfd state=$FF_ST err=${NOW_INFO:-parse_failed} expected=$EXPECT_FF"
  elif [ -n "$EXPECT_FF" ] && { [ "$NOW_CNT" != "1" ] || [ "$NOW_FF" != "$EXPECT_FF" ]; }; then
    log "ff_overwritten_after_pfd state=$FF_ST cnt=${NOW_CNT:-0} val=${NOW_FF:-missing} expected=$EXPECT_FF"
  else
    log "ff_boot_check state=$FF_ST cnt=${NOW_CNT:-0} val=${NOW_FF:-missing}"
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

log_sec_err() {
  if [ "$1" != "$LAST_SEC_ERR" ]; then
    log "$1"
    LAST_SEC_ERR="$1"
  fi
}

fix_sec() {
  U=$(pkg_uid)
  [ -n "$U" ] || { log_sec_err "sec_no_uid"; return 1; }
  G=$(sec_gid)
  [ -n "$G" ] || { log_sec_err "sec_no_gid"; return 1; }
  if [ "$(getprop sys.user.0.ce_available 2>/dev/null)" != "true" ]; then
    if [ "$SEC_WAIT_LOGGED" = "0" ]; then
      log "sec_waiting_fbe uid=$U"
      SEC_WAIT_LOGGED=1
    fi
    return 1
  fi
  if ! mkdir -p /data/sec/camera/galaxyraw /data/sec/log 2>>"$LOG"; then
    log_sec_err "sec_mkdir_failed uid=$U gid=$G"
    return 1
  fi
  if [ ! -d /data/sec/camera ]; then
    log_sec_err "sec_parent_missing path=/data/sec/camera"
    return 1
  fi
  chown -R "$U:$G" /data/sec/camera/galaxyraw 2>>"$LOG"
  chmod 2770 /data/sec/camera/galaxyraw 2>>"$LOG"
  chown "$U:$G" /data/sec/log 2>>"$LOG"
  chmod 2770 /data/sec/log 2>>"$LOG"

  for SD in /data/sec/camera/galaxyraw /data/sec/log; do
    S_META=$(stat -c '%u:%g:%a' "$SD" 2>/dev/null)
    if [ "$S_META" != "$U:$G:2770" ]; then
      log_sec_err "sec_verify_failed path=$SD actual=${S_META:-missing} expected=$U:$G:2770"
      return 1
    fi
  done

  log "sec_fixed uid=$U gid=$G mode=2770"
  LAST_U="$U"
  LAST_SEC_ERR=""
  SEC_DONE=1
  SEC_WAIT_LOGGED=0
  return 0
}

# Remove any stale zygote-namespace bind mounts left over from legacy v2.0/v3.0 modules
unmount_legacy() {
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
    "$R8Q_PATCHED_V38_ROOTLESS_SHA") MODE=r8q_patched_v38_rootless ;;
    "$R8Q_PATCHED_V37_SHA") MODE=r8q_patched_v37 ;;
    "$R8Q_PATCHED_V34_SHA") MODE=r8q_patched_v34 ;;
    "$R8Q_PATCHED_V33_SHA") MODE=r8q_patched_v33 ;;
    "$R8Q_PATCHED_V32_SHA") MODE=r8q_patched_v32 ;;
    "$R8Q_PATCHED_PRE_ND_SHA") MODE=r8q_patched_pre_nd ;;
    *) MODE=unsupported ;;
  esac
  VER=$(dumpsys package "$PKG" 2>/dev/null | sed -n 's/.*versionName=//p' | head -n 1)
  log "installed_sha=$SHA ver=${VER:-unknown} size=$(stat -c %s "$B" 2>/dev/null) mode=$MODE"
  return 0
}

handle_installed() {
  B=$(pkg_path)
  if [ -z "$B" ] || [ ! -f "$B" ]; then
    if [ -n "$LAST_B" ] || [ "$MODE" = "unknown" ]; then
      log "pkg_missing"
    fi
    LAST_B=""
    LAST_SIG=""
    MODE=absent
    SEC_DONE=0
    return 1
  fi
  sig=$(stat -c '%s:%Y' "$B" 2>/dev/null)
  if [ "$B" = "$LAST_B" ] && [ "$sig" = "$LAST_SIG" ] && [ "$MODE" != "unknown" ] && [ "$MODE" != "absent" ]; then
    return 0
  fi
  LAST_B="$B"
  LAST_SIG="$sig"
  if ! detect_mode "$B"; then
    log "apk_check_aborted sha_unreadable"
    return 1
  fi
  case "$MODE" in
    r8q_patched_v38_rootless|r8q_patched_v37|r8q_patched_v34|r8q_patched_v33|r8q_patched_v32|r8q_patched_pre_nd)
      log "installed_sha256_ok identity=$MODE status=supported"
      CUR_SDK=$(getprop ro.build.version.sdk 2>/dev/null)
      case "$CUR_SDK" in ''|*[!0-9]*) CUR_SDK=0 ;; esac
      if [ "$CUR_SDK" -gt 0 ] && [ "$CUR_SDK" -lt 37 ]; then
        log "apk_branch_warn rom_sdk=$CUR_SDK apk_minsdk=37 use_oneui8_apk_branch"
      fi
      if [ "$MODE" != "r8q_patched_v38_rootless" ]; then
        CUR_M=$(getprop ro.product.product.name 2>/dev/null)
        case "$CUR_M" in
          *dm1q*) ;;
          *) log "model_note=r8q_apk_targets_dm1q_feature_xml current=${CUR_M:-empty} set_FORCE_MODEL_dm1qxxx_if_needed" ;;
        esac
      fi
      ;;
    official)
      log "installed_apk_unsupported identity=official reason=missing_r8q_patches_install_companion_apk"
      ;;
    morphe)
      log "installed_apk_unsupported identity=morphe_patches_1.2.0 reason=missing_r8q_patches_install_companion_apk"
      ;;
    *)
      log "installed_sha256_mismatch actual=$CUR_SHA status=unknown_apk expected_v38_rootless=$R8Q_PATCHED_V38_ROOTLESS_SHA expected_v37=$R8Q_PATCHED_V37_SHA expected_v34=$R8Q_PATCHED_V34_SHA expected_v33=$R8Q_PATCHED_V33_SHA expected_v32=$R8Q_PATCHED_V32_SHA"
      ;;
  esac
  unmount_legacy
  fix_sec
  return 0
}

apply_policy
wait_boot
apply_model_prop
check_ff_after_boot
log "boot_ok version=v1.0.3-alpha mgr=$(detect_root_mgr) model=$(getprop ro.product.product.name 2>/dev/null) policy_fail=$POLICY_FAIL"

handle_installed

# Fast initial retry window (up to 60s) right after boot while waiting for FBE unlock
fbe_tries=0
while [ "$MODE" != "absent" ] && [ "$SEC_DONE" != "1" ] && [ "$fbe_tries" -lt 30 ]; do
  sleep 2
  [ -d "$MODDIR" ] && [ ! -f "$MODDIR/remove" ] || exit 0
  if [ "$(getprop sys.user.0.ce_available 2>/dev/null)" = "true" ]; then
    fix_sec
    break
  fi
  fbe_tries=$((fbe_tries + 1))
done

# Lightweight steady-state watcher: reads /data/system/packages.list and stat()
# only (60s cadence); invokes pm path only on install, uninstall, or UID change.
while true; do
  sleep 60
  [ -d "$MODDIR" ] || exit 0
  [ -f "$MODDIR/remove" ] && exit 0
  U=$(pkg_uid)
  if [ -z "$U" ]; then
    if [ -n "$LAST_B" ]; then
      log "pkg_removed"
      LAST_B=""
      LAST_SIG=""
      LAST_U=""
      MODE=absent
      SEC_DONE=0
    fi
    continue
  fi
  if [ -z "$LAST_B" ] || [ ! -f "$LAST_B" ] || [ "$U" != "$LAST_U" ]; then
    handle_installed
    continue
  fi
  SIG=$(stat -c '%s:%Y' "$LAST_B" 2>/dev/null)
  if [ "$SIG" != "$LAST_SIG" ]; then
    handle_installed
  elif [ "$SEC_DONE" != "1" ]; then
    fix_sec
  fi
done
