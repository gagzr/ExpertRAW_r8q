#!/system/bin/sh
# ExpertRAW_r8q v1.0.1-alpha - Cross-ROM early boot fixes (runs before zygote starts)
umask 022
MODDIR=${0%/*}
LOG="$MODDIR/boot.log"
STATE="$MODDIR/runtime.state"
CFG="$MODDIR/config.prop"
FF_KEY=SEC_FLOATING_FEATURE_CAMERA_CONFIG_GALAXYRAW_PLATFORM_VERSION

log() { echo "[$(date '+%m-%d %H:%M:%S')] $*" >> "$LOG"; }
sha_file() {
  [ -f "$1" ] || return 1
  sha256sum "$1" 2>/dev/null | awk '{print $1}' | tr 'A-F' 'a-f'
}
cfg_get() {
  [ -f "$CFG" ] || return 0
  awk -F= -v k="$1" '
    /^[[:space:]]*#/ { next }
    {
      key=$1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", key)
      if (key == k) {
        val=$0; sub(/^[^=]*=/, "", val); gsub(/^[[:space:]]+|[[:space:]]+$/, "", val)
        print val; exit
      }
    }
  ' "$CFG" 2>/dev/null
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

# Load shared XML parser/rewriter for $FF_KEY
. "$MODDIR/ff_xml.sh"

: > "$LOG"
ROOT_MGR=$(detect_root_mgr)
log "post_fs_data_start version=v1.0.1-alpha mgr=$ROOT_MGR"

FORCE_MODEL=$(cfg_get FORCE_MODEL)
FORCE_PV=$(cfg_get FORCE_PLATFORM_VERSION)
FORCE_CHI=$(cfg_get FORCE_CHI_PATCH)
[ -n "$FORCE_CHI" ] || FORCE_CHI=auto

SDK=$(getprop ro.build.version.sdk 2>/dev/null)
ONEUI=$(getprop ro.build.version.oneui 2>/dev/null)
case "$SDK" in ''|*[!0-9]*) SDK=0 ;; esac
case "$ONEUI" in ''|*[!0-9]*) ONEUI=0 ;; esac
log "rom_detect sdk=$SDK oneui=$ONEUI sys_name=$(getprop ro.product.system.name 2>/dev/null) cur_prod=$(getprop ro.product.product.name 2>/dev/null) vendor_dev=$(getprop ro.product.vendor.device 2>/dev/null) unica=$(getprop ro.unica.version 2>/dev/null)"

# 1) Cross-ROM model spoof: auto-detect base Samsung model from system/system_ext/device
#    instead of hardcoding dm1qxxx (supports S22/S23/S24/S25/S26/Fold/Flip One UI ports).
SUPPORTED_RE='(b6q|b7r|b7s|b0q|b0s|g0q|g0s|r0q|r0s|dm1q|dm1s|dm2q|dm2s|dm3q|dm3s|e1q|e1s|e2q|e2s|e3q|e3s|e6q|m1q|m1s|m2q|m2s|m3q|m3s|pa1q|pa1s|pa2q|pa2s|pa3q|pa3s|psq|q4q|q5q|q6aq|q6q|q7m|q7q|v5q)'

is_supported_model() {
  echo "$1" | grep -Eq "$SUPPORTED_RE"
}

TARGET_MODEL=""
MODEL_SRC=""
if [ -n "$FORCE_MODEL" ]; then
  TARGET_MODEL="$FORCE_MODEL"
  MODEL_SRC="config.prop"
else
  CUR_PROD=$(getprop ro.product.product.name 2>/dev/null)
  if [ -n "$CUR_PROD" ] && is_supported_model "$CUR_PROD"; then
    TARGET_MODEL="$CUR_PROD"
    MODEL_SRC="already_supported"
  else
    for PKEY in ro.product.system.name ro.product.system_ext.name ro.product.device ro.product.system.device; do
      CAND=$(getprop "$PKEY" 2>/dev/null)
      if [ -n "$CAND" ] && is_supported_model "$CAND"; then
        TARGET_MODEL="$CAND"
        MODEL_SRC="$PKEY"
        break
      fi
    done
  fi
fi
if [ -z "$TARGET_MODEL" ]; then
  TARGET_MODEL="dm1qxxx"
  MODEL_SRC="fallback_dm1qxxx"
fi

if [ "$MODEL_SRC" = "already_supported" ]; then
  log "prop_model src=$MODEL_SRC val=$TARGET_MODEL"
else
  if find_resetprop; then
    RP_DESC="$RP_BIN${RP_SUB:+ $RP_SUB}"
    run_resetprop ro.product.product.name "$TARGET_MODEL" >> "$LOG" 2>&1
    rc=$?
    val=$(getprop ro.product.product.name 2>/dev/null)
    if [ "$val" != "$TARGET_MODEL" ]; then
      run_resetprop -n ro.product.product.name "$TARGET_MODEL" >> "$LOG" 2>&1
      rc2=$?
      val=$(getprop ro.product.product.name 2>/dev/null)
      log "prop_model src=$MODEL_SRC rp=$RP_DESC rc=$rc/$rc2 val=${val:-empty}"
    else
      log "prop_model src=$MODEL_SRC rp=$RP_DESC rc=$rc val=$val"
    fi
  else
    log "prop_resetprop_missing mgr=$ROOT_MGR target=$TARGET_MODEL"
  fi
fi

# 2) Cross-ROM platform version detection (One UI 8-9.x / SDK 36-37+)
ROM_BRANCH=unknown
FF_VAL=""
FF_NOTE=""
if [ -n "$FORCE_PV" ]; then
  FF_VAL="$FORCE_PV"
  ROM_BRANCH="override"
elif [ "$SDK" -ge 37 ] || [ "$ONEUI" -ge 90000 ]; then
  ROM_BRANCH="oneui9_sdk37"
  FF_VAL="17.06.01"
elif [ "$SDK" -eq 36 ] && [ "$ONEUI" -ge 80500 ]; then
  ROM_BRANCH="oneui85_sdk36"
  FF_VAL="16.05.01"
  FF_NOTE="unverified_oneui8x_default_override_in_config_prop"
elif [ "$SDK" -eq 36 ] || [ "$ONEUI" -ge 80000 ]; then
  ROM_BRANCH="oneui80_sdk36"
  FF_VAL="16.01.01"
  FF_NOTE="unverified_oneui8x_default_override_in_config_prop"
fi

FF_SRC=/system/etc/floating_feature.xml
FF_OUT="$MODDIR/ff_floating_feature.xml"
FF_STATE=skipped

if [ -z "$FF_VAL" ]; then
  log "ff_skipped unsupported_sdk=$SDK oneui=$ONEUI"
elif [ -f "$FF_SRC" ]; then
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
  FF_NEEDS_PATCH=1
  if [ "$INS_RC" -eq 0 ] && [ "$CUR_CNT" = "1" ]; then
    if [ -n "$FORCE_PV" ]; then
      [ "$CUR_FF" = "$FF_VAL" ] && FF_NEEDS_PATCH=0
    elif [ -n "$CUR_FF" ] && [ -n "$WANT_MINOR" ] && [ "$CUR_MINOR" = "$WANT_MINOR" ]; then
      FF_NEEDS_PATCH=0
    fi
  fi
  if [ "$FF_NEEDS_PATCH" = "0" ]; then
    log "ff_already_ok val=$CUR_FF branch=$ROM_BRANCH"
    FF_STATE="existing:$CUR_FF"
  else
    TMP="$FF_OUT.tmp.$$"
    rm -f "$TMP"
    if [ "${CUR_CNT:-0}" -gt 0 ]; then
      log "ff_replacing_existing cnt=$CUR_CNT old=${CUR_FF:-empty} new=$FF_VAL branch=$ROM_BRANCH"
    fi
    if rewrite_ff "$FF_SRC" "$FF_VAL" > "$TMP" 2>>"$LOG"; then
      NEW_INFO=$(inspect_ff "$TMP")
      FF_CNT=$(echo "$NEW_INFO" | awk -F'\t' '{print $1}')
      NEW_FF=$(echo "$NEW_INFO" | awk -F'\t' '{print $2}')
      if [ "$FF_CNT" = "1" ] && [ "$NEW_FF" = "$FF_VAL" ]; then
        chown 0:0 "$TMP" 2>/dev/null
        chmod 0644 "$TMP"
        chcon u:object_r:system_file:s0 "$TMP" 2>>"$LOG" || log "ff_chcon_failed"
        mv -f "$TMP" "$FF_OUT"
        if mount --bind "$FF_OUT" "$FF_SRC" 2>>"$LOG"; then
          V_INFO=$(inspect_ff "$FF_SRC")
          VERIFY_CNT=$(echo "$V_INFO" | awk -F'\t' '{print $1}')
          VERIFY_FF=$(echo "$V_INFO" | awk -F'\t' '{print $2}')
          if [ "$VERIFY_CNT" = "1" ] && [ "$VERIFY_FF" = "$FF_VAL" ]; then
            log "ff_mounted pv=$FF_VAL prev=${CUR_FF:-absent} prev_cnt=${CUR_CNT:-0} branch=$ROM_BRANCH${FF_NOTE:+ note=$FF_NOTE}"
            FF_STATE="mounted:$FF_VAL"
          else
            log "ff_mount_verify_failed count=${VERIFY_CNT:-0} actual=${VERIFY_FF:-empty} expected=$FF_VAL"
            FF_STATE="verify_failed"
          fi
        else
          log "ff_mount_failed"
          FF_STATE="mount_failed"
        fi
      else
        log "ff_inject_verify_failed count=${FF_CNT:-0} val=${NEW_FF:-empty} expected=$FF_VAL"
        rm -f "$TMP"
        FF_STATE="inject_failed"
      fi
    else
      log "ff_inject_failed"
      rm -f "$TMP"
      FF_STATE="inject_failed"
    fi
  fi
else
  log "ff_src_missing"
  FF_STATE="src_missing"
fi

# 3) Cross-ROM vendor CHI HAL multiFrameEv fix:
#    - Fast path: known Unica 3.2.1 stock SHA (5c57d8f4...) -> pre-verified .so (58c80230...)
#    - Cache path: previously pattern-patched .so keyed by stock SHA in $MODDIR/cache/
#    - Dynamic path: chi_patch.sh pattern-scans & patches unknown r8q CHI builds safely
CHI_SRC=/vendor/lib64/hw/com.qti.chi.override.so
CHI_PREBUILT="$MODDIR/files/com.qti.chi.override.patched.so"
CHI_PATCHER="$MODDIR/chi_patch.sh"
CHI_CACHE_DIR="$MODDIR/cache"
CHI_ORIG_SHA=5c57d8f4e95187943399df52811d105dbc9263897dde211e2a3865152687f13e
CHI_PATCHED_SHA=58c80230e1311708776b9a6bcb9e2b03784a73c020417d6993e2240fba5dd8fe
CHI_MODE=skipped

mount_chi() {
  M_SO="$1"
  M_TAG="$2"
  chown 0:0 "$M_SO" 2>/dev/null
  chmod 0644 "$M_SO"
  chcon u:object_r:vendor_file:s0 "$M_SO" 2>>"$LOG" || log "chi_chcon_failed tag=$M_TAG"
  if mount --bind "$M_SO" "$CHI_SRC" 2>>"$LOG"; then
    mount -o remount,bind,ro "$CHI_SRC" 2>/dev/null
    VSHA=$(sha_file "$CHI_SRC")
    ESHA=$(sha_file "$M_SO")
    if [ -n "$VSHA" ] && [ "$VSHA" = "$ESHA" ]; then
      log "chi_mounted mode=$M_TAG sha=$VSHA"
      CHI_MODE="mounted:$M_TAG"
      return 0
    else
      log "chi_mount_verify_failed mode=$M_TAG actual=${VSHA:-missing} expected=${ESHA:-missing}"
      umount -l "$CHI_SRC" 2>/dev/null
      CHI_MODE="verify_failed"
      return 1
    fi
  fi
  log "chi_mount_failed mode=$M_TAG"
  CHI_MODE="mount_failed"
  return 1
}

if [ "$FORCE_CHI" = "off" ]; then
  log "chi_skipped config=off"
elif [ ! -f "$CHI_SRC" ]; then
  log "chi_src_missing"
else
  CSHA=$(sha_file "$CHI_SRC")
  if [ "$CSHA" = "$CHI_PATCHED_SHA" ]; then
    log "chi_already_patched sha=$CSHA"
    CHI_MODE="already_patched"
  elif [ "$FORCE_CHI" != "force_pattern" ] && [ "$CSHA" = "$CHI_ORIG_SHA" ] && [ -f "$CHI_PREBUILT" ]; then
    PSHA=$(sha_file "$CHI_PREBUILT")
    if [ "$PSHA" = "$CHI_PATCHED_SHA" ]; then
      mount_chi "$CHI_PREBUILT" "prebuilt_fastpath"
    else
      log "chi_prebuilt_sha_mismatch actual=${PSHA:-missing} expected=$CHI_PATCHED_SHA"
    fi
  elif [ "$FORCE_CHI" = "known_only" ] && [ "$CSHA" != "$CHI_ORIG_SHA" ]; then
    log "chi_skipped mode=known_only src_sha=${CSHA:-missing}"
    CHI_MODE="known_only_skipped"
  else
    mkdir -p "$CHI_CACHE_DIR" 2>/dev/null
    chown 0:0 "$CHI_CACHE_DIR" 2>/dev/null
    chmod 0755 "$CHI_CACHE_DIR" 2>/dev/null
    PATCHER_TAG="nopatcher"
    if [ -f "$CHI_PATCHER" ]; then
      PATCHER_TAG=$(sha_file "$CHI_PATCHER" | cut -c1-12)
      [ -n "$PATCHER_TAG" ] || PATCHER_TAG="unknown"
    fi
    CACHE_SO="$CHI_CACHE_DIR/chi_${CSHA}_${PATCHER_TAG}.so"
    CACHE_SHA_FILE="$CACHE_SO.sha256"
    # Prune stale cached files from older ROM HALs or older chi_patch.sh versions
    for old_f in "$CHI_CACHE_DIR"/chi_*; do
      [ -f "$old_f" ] || continue
      if [ "$old_f" != "$CACHE_SO" ] && [ "$old_f" != "$CACHE_SHA_FILE" ]; then
        rm -f "$old_f"
      fi
    done
    SRC_SZ=$(stat -c %s "$CHI_SRC" 2>/dev/null)
    CACHE_VALID=0
    if [ "$FORCE_CHI" != "force_pattern" ] && [ -s "$CACHE_SO" ] && [ -s "$CACHE_SHA_FILE" ]; then
      C_SZ=$(stat -c %s "$CACHE_SO" 2>/dev/null)
      C_ACT=$(sha_file "$CACHE_SO")
      C_EXP=$(awk '{print $1; exit}' "$CACHE_SHA_FILE" 2>/dev/null | tr 'A-F' 'a-f')
      if [ "$C_SZ" = "$SRC_SZ" ] && [ -n "$C_ACT" ] && [ "$C_ACT" = "$C_EXP" ]; then
        if [ "$CSHA" = "$CHI_ORIG_SHA" ] && [ "$C_ACT" != "$CHI_PATCHED_SHA" ]; then
          log "chi_cache_invalid reason=known_sha_mismatch actual=$C_ACT expected=$CHI_PATCHED_SHA"
        else
          CACHE_VALID=1
        fi
      else
        log "chi_cache_invalid reason=integrity_mismatch sz=${C_SZ:-0}/${SRC_SZ:-0}"
      fi
      if [ "$CACHE_VALID" = "0" ]; then
        rm -f "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
      fi
    fi
    if [ "$CACHE_VALID" = "1" ]; then
      mount_chi "$CACHE_SO" "pattern_cache"
    elif [ -f "$CHI_PATCHER" ]; then
      log "chi_pattern_scan_start src_sha=${CSHA:-missing} patcher=$PATCHER_TAG"
      PATCH_OUT=$(sh "$CHI_PATCHER" "$CHI_SRC" "$CACHE_SO" 2>&1)
      PRC=$?
      if [ "$PRC" -eq 0 ] && [ -s "$CACHE_SO" ]; then
        NEW_SHA=$(sha_file "$CACHE_SO")
        if [ "$CSHA" = "$CHI_ORIG_SHA" ] && [ "$NEW_SHA" != "$CHI_PATCHED_SHA" ]; then
          rm -f "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
          log "chi_pattern_aborted reason=known_sha_mismatch actual=${NEW_SHA:-missing} expected=$CHI_PATCHED_SHA"
          CHI_MODE="sha_mismatch"
        elif [ -n "$NEW_SHA" ]; then
          echo "$NEW_SHA" > "$CACHE_SHA_FILE"
          chown 0:0 "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
          chmod 0644 "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
          log "chi_pattern_patched $PATCH_OUT sha=$NEW_SHA"
          mount_chi "$CACHE_SO" "pattern_dynamic"
        else
          rm -f "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
          log "chi_pattern_aborted reason=sha_failed"
          CHI_MODE="sha_failed"
        fi
      elif [ "$PRC" -eq 2 ]; then
        log "chi_already_patched_pattern"
        CHI_MODE="already_patched"
      else
        rm -f "$CACHE_SO" "$CACHE_SHA_FILE" 2>/dev/null
        log "chi_pattern_skipped rc=$PRC $PATCH_OUT"
        CHI_MODE="pattern_skipped"
      fi
    else
      log "chi_patcher_missing src_sha=${CSHA:-missing}"
      CHI_MODE="patcher_missing"
    fi
  fi
fi

# Save detected runtime state for service.sh branch/model diagnostics
cat > "$STATE" <<EOF
ROM_BRANCH=$ROM_BRANCH
SDK=$SDK
ONEUI=$ONEUI
TARGET_MODEL=$TARGET_MODEL
MODEL_SRC=$MODEL_SRC
FF_VAL=$FF_VAL
FF_STATE=$FF_STATE
CHI_MODE=$CHI_MODE
EOF
chmod 0644 "$STATE" 2>/dev/null

log "post_fs_data_done branch=$ROM_BRANCH model=$TARGET_MODEL ff=$FF_STATE chi=$CHI_MODE"
