#!/system/bin/sh
# ExpertRAW_r8q v1.0.1-alpha - Dynamic ARM64 ELF patcher for com.qti.chi.override.so
# Injects samsung.android.sensor.multiFrameEv = round(AecExposure[15]) in
# OfflineBayerToYuvSessionProcessResult via unique instruction signature + dynamic
# string/PT_LOAD/frame-slot discovery (no hardcoded offsets).
#
# Usage: chi_patch.sh <src_so> <dst_so>
# Exit:  0 = patched OK (writes <dst_so>)
#        2 = already patched
#        1 = aborted safely (reason=... printed to stderr; <dst_so> not created)

SRC="$1"
DST="$2"

die() {
  echo "reason=$*" >&2
  rm -f "$DST.tmp.$$" 2>/dev/null
  exit 1
}

[ -n "$SRC" ] && [ -n "$DST" ] || die "missing_args"
[ -f "$SRC" ] || die "src_missing"

BB=""
for cand in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox busybox; do
  if command -v "$cand" >/dev/null 2>&1; then
    BB="$cand"
    break
  fi
done
[ -n "$BB" ] || die "busybox_missing"

AWK="$BB awk"
OD="$BB od"
DD="$BB dd"
STRINGS="$BB strings"
PRINTF="$BB printf"

SRC_SIZE=$(stat -c %s "$SRC" 2>/dev/null)
[ -n "$SRC_SIZE" ] && [ "$SRC_SIZE" -gt 4096 ] || die "src_too_small"

# 1) Parse ELF64 little-endian AArch64 header and PT_LOAD segments
ELF_INFO=$(
  $DD if="$SRC" bs=1 count=64 2>/dev/null | $OD -An -tu1 -v | $AWK '
    { for (i=1; i<=NF; i++) b[n++] = $i + 0 }
    END {
      if (n < 64) { print "ERR=short_ehdr"; exit }
      if (b[0]!=127 || b[1]!=69 || b[2]!=76 || b[3]!=70) { print "ERR=bad_magic"; exit }
      if (b[4]!=2 || b[5]!=1) { print "ERR=not_elf64_le"; exit }
      mach = b[18] + b[19]*256
      if (mach != 183) { print "ERR=not_aarch64"; exit }
      phoff = 0; mult = 1
      for (i=0; i<8; i++) { phoff += b[32+i]*mult; mult *= 256 }
      phent = b[54] + b[55]*256
      phnum = b[56] + b[57]*256
      printf "PHOFF=%.0f PHENT=%d PHNUM=%d\n", phoff, phent, phnum
    }
  '
)
case "$ELF_INFO" in
  ERR=*) die "${ELF_INFO#ERR=}" ;;
  PHOFF=*) ;;
  *) die "ehdr_parse_failed" ;;
esac
eval "$ELF_INFO"
[ "$PHENT" -ge 56 ] && [ "$PHNUM" -ge 2 ] || die "bad_phdr_table"

PHT_BYTES=$((PHENT * PHNUM))
SEG_INFO=$(
  $DD if="$SRC" bs=1 skip="$PHOFF" count="$PHT_BYTES" 2>/dev/null | $OD -An -tu1 -v | $AWK -v phent="$PHENT" -v phnum="$PHNUM" '
    function u32(o) { return b[o] + b[o+1]*256 + b[o+2]*65536 + b[o+3]*16777216 }
    function u64(o,   v, m, k) { v=0; m=1; for (k=0; k<8; k++) { v += b[o+k]*m; m *= 256 } return v }
    { for (i=1; i<=NF; i++) b[n++] = $i + 0 }
    END {
      if (n < phent*phnum) { print "ERR=short_pht"; exit }
      ro_idx=-1; tx_idx=-1; next_off=-1
      for (i=0; i<phnum; i++) {
        o = i * phent
        pt = u32(o); pf = u32(o+4)
        po = u64(o+8); pv = u64(o+16); pfs = u64(o+32); pms = u64(o+40)
        if (pt == 1) {
          if (pf == 4 && ro_idx < 0) {
            ro_idx=i; ro_off=po; ro_va=pv; ro_fs=pfs
          } else if (pf == 5 && tx_idx < 0) {
            tx_idx=i; tx_off=po; tx_va=pv; tx_fs=pfs; tx_ms=pms
          }
          loads[lc++] = po
        }
      }
      if (ro_idx < 0) { print "ERR=no_rodata_seg"; exit }
      if (tx_idx < 0) { print "ERR=no_text_seg"; exit }
      for (i=0; i<lc; i++) {
        if (loads[i] > tx_off && (next_off < 0 || loads[i] < next_off)) next_off = loads[i]
      }
      if (next_off < 0) { print "ERR=no_next_seg"; exit }
      printf "RO_OFF=%.0f RO_VA=%.0f RO_FS=%.0f TX_IDX=%d TX_OFF=%.0f TX_VA=%.0f TX_FS=%.0f TX_MS=%.0f NEXT_OFF=%.0f\n", ro_off, ro_va, ro_fs, tx_idx, tx_off, tx_va, tx_fs, tx_ms, next_off
    }
  '
)
case "$SEG_INFO" in
  ERR=*) die "${SEG_INFO#ERR=}" ;;
  RO_OFF=*) ;;
  *) die "pht_parse_failed" ;;
esac
eval "$SEG_INFO"

# 2) Dynamically locate "samsung.android.sensor" and "multiFrameEv" in RO PT_LOAD
RO_STRS=$(
  $DD if="$SRC" bs=4096 skip=$((RO_OFF / 4096)) count=$(((RO_FS + 4095) / 4096)) 2>/dev/null | \
    $STRINGS -t d | $AWK -v rofs="$RO_FS" '
      $2 == "samsung.android.sensor" && ($1+0) < rofs { if (sc==0) s=$1+0; sc++ }
      $2 == "multiFrameEv"           && ($1+0) < rofs { if (mc==0) m=$1+0; mc++ }
      END {
        if (sc != 1) { print "ERR=sensor_str_count_" (sc+0); exit }
        if (mc != 1) { print "ERR=mfev_str_count_" (mc+0); exit }
        printf "SEC_OFF=%d TAG_OFF=%d\n", s, m
      }
    '
)
case "$RO_STRS" in
  ERR=*) die "${RO_STRS#ERR=}" ;;
  SEC_OFF=*) ;;
  *) die "rodata_str_scan_failed" ;;
esac
eval "$RO_STRS"

# Adjust offset if RO_OFF is not 4096-byte aligned (skip started RO_OFF%4096 bytes early)
if [ $((RO_OFF % 4096)) -ne 0 ]; then
  SEC_OFF=$((SEC_OFF - (RO_OFF % 4096)))
  TAG_OFF=$((TAG_OFF - (RO_OFF % 4096)))
fi
SEC_VA=$((RO_VA + SEC_OFF))
TAG_VA=$((RO_VA + TAG_OFF))

# 3) Scan RX PT_LOAD (TX) for unique 7-word OfflineBayerToYuvSessionProcessResult hook signature:
#    d71640f9  ldr x23, [x22, #0x28]
#    c00240f9  ldr x0,  [x22]
#    e0023fd6  blr x23
#    ea6340f9  ldr x10, [sp, #0xc0]
#    6a0000b4  cbz x10, +0xc
#    403d40bd  ldr s0,  [x10, #0x3c]
#    0c000014  b   +0x30            <-- hook site (or already patched b -> tramp)
[ $((TX_OFF % 4096)) -eq 0 ] || die "tx_off_unaligned"
[ $((TX_FS % 4)) -eq 0 ] || die "tx_fs_unaligned"
TX_WORDS=$((TX_FS / 4))
SCAN_INFO=$(
  $DD if="$SRC" bs=4 skip=$((TX_OFF / 4)) count="$TX_WORDS" 2>/dev/null | \
    $OD -An -tx4 -w4 -v | $AWK -v tx_off="$TX_OFF" -v tx_va="$TX_VA" -v tx_fs="$TX_FS" '
      function hex2u(s,   i, c, v, idx) {
        v = 0; s = tolower(s)
        for (i=1; i<=length(s); i++) {
          c = substr(s, i, 1)
          idx = index("0123456789abcdef", c) - 1
          if (idx < 0) return -1
          v = v*16 + idx
        }
        return v
      }
      BEGIN {
        p0="f94016d7"; p1="f94002c0"; p2="d63f02e0"
        p3="f94063ea"; p4="b400006a"; p5="bd403d40"; p6="1400000c"
        max_tramp = int((tx_fs + 15) / 16) * 16 + 16
      }
      {
        w = tolower($1)
        idx = n % 128
        hist[idx] = w
        w0=w1; w1=w2; w2=w3; w3=w4; w4=w5; w5=w6; w6=w
        if (n >= 6 && w0==p0 && w1==p1 && w2==p2 && w3==p3 && w4==p4 && w5==p5) {
          if (w6 == p6) {
            mc++
            h_idx = n
            # Search back up to 60 words before w0 inside 128-slot ring buffer (no overwrite)
            fvt = ""
            end_i = n - 6
            for (k = end_i - 1; k >= end_i - 60 && k >= 0; k--) {
              hw = hist[k % 128]
              if (hw == "d63f0120") {
                for (j = k - 1; j >= k - 8 && j >= 0; j--) {
                  jw = hex2u(hist[j % 128])
                  # mask 0xffe003ff == 0xf84003a9 (ldur x9, [x29, #imm9])
                  top11 = int(jw / 2097152) # >> 21
                  low10 = jw % 1024
                  if (top11 == 1986 && low10 == 937) {
                    fvt = hist[j % 128]
                    break
                  }
                }
                if (fvt != "") break
              }
            }
          } else {
            wu = hex2u(w6)
            if (int(wu / 67108864) == 5) { # opcode 0x14xxxxxx..0x17xxxxxx (b imm26)
              imm = wu % 67108864
              if (imm >= 33554432) imm -= 67108864
              target = n * 4 + imm * 4
              if (target >= tx_fs - 256 && target <= max_tramp) patched++
            }
          }
        }
        n++
      }
      END {
        if (patched >= 1 && mc == 0) { print "ALREADY=1"; exit }
        if (mc != 1) { print "ERR=hook_sig_count_" (mc+0); exit }
        if (fvt == "") { print "ERR=find_vendor_tag_slot_missing"; exit }
        printf "HOOK_REL=%d FVT_WORD=0x%s\n", h_idx * 4, fvt
      }
    '
)
case "$SCAN_INFO" in
  ALREADY=1) exit 2 ;;
  ERR=*) die "${SCAN_INFO#ERR=}" ;;
  HOOK_REL=*) ;;
  *) die "text_scan_failed" ;;
esac
eval "$SCAN_INFO"

HOOK_OFF=$((TX_OFF + HOOK_REL))
HOOK_VA=$((TX_VA + HOOK_REL))
RET_VA=$((HOOK_VA + 48)) # +0x30

# 4) Pick 16-byte aligned trampoline in zero-padding tail of TX PT_LOAD
TX_END=$((TX_OFF + TX_FS))
ALIGN16=$(((TX_END + 15) / 16 * 16))
TRAMP_SIZE=100 # 25 * 4 bytes

if [ $((ALIGN16 + 16 + TRAMP_SIZE)) -le "$NEXT_OFF" ]; then
  TRAMP_OFF=$((ALIGN16 + 16)) # leaves 16B guard gap (matches prebuilt 0x327b20 on stock 5c57d8f4)
else
  TRAMP_OFF="$ALIGN16"
fi
[ $((TRAMP_OFF + TRAMP_SIZE)) -le "$NEXT_OFF" ] || die "no_trampoline_space"

# Verify all 100 trampoline bytes are zero
NZ=$($DD if="$SRC" bs=1 skip="$TRAMP_OFF" count="$TRAMP_SIZE" 2>/dev/null | $OD -An -tu1 -v | $AWK '{ for(i=1;i<=NF;i++) if ($i+0 != 0) c++ } END { print c+0 }')
[ "$NZ" -eq 0 ] || die "trampoline_space_nonzero"

TRAMP_VA=$((TX_VA + (TRAMP_OFF - TX_OFF)))
NEW_TX_SZ=$((TRAMP_OFF + TRAMP_SIZE - TX_OFF))

# 5) Assemble hook (4B), trampoline (100B), and PH[TX] filesz/memsz (16B) in pure awk
TMP="$DST.tmp.$$"
rm -f "$TMP"
cp "$SRC" "$TMP" || die "copy_failed"

# Check copy size matches source
TMP_SZ=$(stat -c %s "$TMP" 2>/dev/null)
[ "$TMP_SZ" = "$SRC_SIZE" ] || die "copy_size_mismatch"

AWK_EMIT='
    function hex2u(s,   i, c, v, idx) {
      sub(/^0x/, "", s); s = tolower(s); v = 0
      for (i=1; i<=length(s); i++) {
        idx = index("0123456789abcdef", substr(s,i,1)) - 1
        v = v*16 + idx
      }
      return v
    }
    function mod(a, m,   r) { r = a % m; if (r < 0) r += m; return r }
    function enc_b(src, dst,   d, imm) {
      d = dst - src
      if (mod(d, 4) != 0 || d < -134217728 || d >= 134217728) { exit 1 }
      imm = mod(d / 4, 67108864)
      return 335544320 + imm # 0x14000000
    }
    function enc_adrp(pc, rd, target_va,   pc_pg, t_pg, d, immlo, immhi) {
      pc_pg = int(pc / 4096) * 4096
      t_pg  = int(target_va / 4096) * 4096
      d = (t_pg - pc_pg) / 4096
      if (d < -1048576 || d >= 1048576) { exit 1 }
      d = mod(d, 2097152) # 21-bit signed
      immlo = d % 4
      immhi = int(d / 4)
      return 2415919104 + immlo*536870912 + immhi*32 + rd # 0x90000000
    }
    function enc_add_imm(rd, rn, imm12) {
      return 2432696320 + imm12*1024 + rn*32 + rd # 0x91000000
    }
    function enc_cbz_x(rt, src, dst,   d, imm) {
      d = dst - src
      if (mod(d, 4) != 0 || d < -1048576 || d >= 1048576) { exit 1 }
      imm = mod(d / 4, 524288)
      return 3019898880 + imm*32 + rt # 0xb4000000
    }
    function enc_cbz_w(rt, src, dst,   d, imm) {
      d = dst - src
      if (mod(d, 4) != 0 || d < -1048576 || d >= 1048576) { exit 1 }
      imm = mod(d / 4, 524288)
      return 872415232 + imm*32 + rt # 0x34000000
    }
    function enc_cbnz_w(rt, src, dst,   d, imm) {
      d = dst - src
      if (mod(d, 4) != 0 || d < -1048576 || d >= 1048576) { exit 1 }
      imm = mod(d / 4, 524288)
      return 889192448 + imm*32 + rt # 0x35000000
    }
    function emit32(v,   k) {
      for (k=0; k<4; k++) { printf "%c", v % 256; v = int(v / 256) }
    }
    function emit64(v,   k) {
      for (k=0; k<8; k++) { printf "%c", v % 256; v = int(v / 256) }
    }
    BEGIN {
      hook_w = enc_b(hook_va, tramp_va)
      fvt_w  = hex2u(fvt_hex)
      skip_va = tramp_va + 22 * 4
      i = 0
      w[i++] = hex2u("a9bd7bf3")                                 # 0:  stp x19, x30, [sp, #-0x30]!
      w[i++] = hex2u("3d8007e0")                                 # 1:  str q0, [sp, #0x10]
      w[i++] = hex2u("b90023ff")                                 # 2:  str wzr, [sp, #0x20]
      w[i++] = hex2u("1e240008")                                 # 3:  fcvtas w8, s0
      w[i++] = hex2u("b90027e8")                                 # 4:  str w8, [sp, #0x24]
      w[i++] = fvt_w                                             # 5:  ldur x9, [x29, #imm9] (dynamic!)
      w[i++] = enc_cbz_x(9, tramp_va + 6*4, skip_va)             # 6:  cbz x9, skip
      w[i++] = enc_adrp(tramp_va + 7*4, 0, sec_va)               # 7:  adrp x0, sec_page
      w[i++] = enc_add_imm(0, 0, sec_va % 4096)                  # 8:  add x0, x0, #sec_off
      w[i++] = enc_adrp(tramp_va + 9*4, 1, tag_va)               # 9:  adrp x1, tag_page
      w[i++] = enc_add_imm(1, 1, tag_va % 4096)                  # 10: add x1, x1, #tag_off
      w[i++] = enc_add_imm(2, 31, 32)                            # 11: add x2, sp, #0x20
      w[i++] = hex2u("d63f0120")                                 # 12: blr x9
      w[i++] = enc_cbnz_w(0, tramp_va + 13*4, skip_va)           # 13: cbnz w0, skip
      w[i++] = hex2u("b94023e1")                                 # 14: ldr w1, [sp, #0x20]
      w[i++] = enc_cbz_w(1, tramp_va + 15*4, skip_va)            # 15: cbz w1, skip
      w[i++] = hex2u("f94026c8")                                 # 16: ldr x8, [x22, #0x48]
      w[i++] = enc_cbz_x(8, tramp_va + 17*4, skip_va)            # 17: cbz x8, skip
      w[i++] = hex2u("f94002c0")                                 # 18: ldr x0, [x22]
      w[i++] = enc_add_imm(2, 31, 36)                            # 19: add x2, sp, #0x24
      w[i++] = hex2u("52800023")                                 # 20: mov w3, #1
      w[i++] = hex2u("d63f0100")                                 # 21: blr x8
      w[i++] = hex2u("3dc007e0")                                 # 22: ldr q0, [sp, #0x10]
      w[i++] = hex2u("a8c37bf3")                                 # 23: ldp x19, x30, [sp], #0x30
      w[i++] = enc_b(tramp_va + 24*4, ret_va)                    # 24: b ret_va

      if (mode == "hook") { emit32(hook_w) }
      else if (mode == "tramp") { for (k=0; k<i; k++) emit32(w[k]) }
      else if (mode == "phsz") { emit64(new_tx_sz); emit64(new_tx_sz) }
      else { exit 1 }
    }
'

emit_part() {
  $AWK -v mode="$1" -v hook_va="$HOOK_VA" -v ret_va="$RET_VA" -v tramp_va="$TRAMP_VA" \
       -v sec_va="$SEC_VA" -v tag_va="$TAG_VA" -v fvt_hex="$FVT_WORD" \
       -v new_tx_sz="$NEW_TX_SZ" "$AWK_EMIT"
}

PHSZ_OFF=$((PHOFF + TX_IDX * PHENT + 32))
emit_part hook  | $DD of="$TMP" bs=1 seek="$HOOK_OFF"  conv=notrunc 2>/dev/null || die "write_hook_failed"
emit_part tramp | $DD of="$TMP" bs=1 seek="$TRAMP_OFF" conv=notrunc 2>/dev/null || die "write_tramp_failed"
emit_part phsz  | $DD of="$TMP" bs=1 seek="$PHSZ_OFF"  conv=notrunc 2>/dev/null || die "write_phsz_failed"

# Final size + ELF64 LE AArch64 header + hook branch target sanity check
OUT_SIZE=$(stat -c %s "$TMP" 2>/dev/null)
[ "$OUT_SIZE" = "$SRC_SIZE" ] || die "out_size_mismatch"

OUT_EHDR=$($DD if="$TMP" bs=1 count=20 2>/dev/null | $OD -An -tu1 -v | $AWK '
  { for (i=1; i<=NF; i++) b[n++] = $i + 0 }
  END {
    if (n>=20 && b[0]==127 && b[1]==69 && b[2]==76 && b[3]==70 && b[4]==2 && b[5]==1 && (b[18]+b[19]*256)==183) print "OK"
    else print "BAD"
  }
')
[ "$OUT_EHDR" = "OK" ] || die "post_patch_bad_ehdr"

EXP_HOOK_HEX=$(emit_part hook | $OD -An -tx4 -w4 -v | $AWK '{print tolower($1)}')
ACT_HOOK_HEX=$($DD if="$TMP" bs=1 skip="$HOOK_OFF" count=4 2>/dev/null | $OD -An -tx4 -w4 -v | $AWK '{print tolower($1)}')
[ -n "$EXP_HOOK_HEX" ] && [ "$ACT_HOOK_HEX" = "$EXP_HOOK_HEX" ] || die "post_patch_hook_mismatch"

chmod 0644 "$TMP" 2>/dev/null
chown 0:0 "$TMP" 2>/dev/null
mv -f "$TMP" "$DST" || die "mv_failed"
printf "hook=0x%x tramp=0x%x sec=0x%x tag=0x%x fvt=%s new_tx_sz=0x%x\n" "$HOOK_OFF" "$TRAMP_OFF" "$SEC_VA" "$TAG_VA" "$FVT_WORD" "$NEW_TX_SZ"
exit 0
