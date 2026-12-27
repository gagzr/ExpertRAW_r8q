#!/system/bin/sh
PKG=com.samsung.android.app.galaxyraw

B=$(pm path "$PKG" 2>/dev/null | sed -n 's/^package://p' | head -n 1)
if [ -z "$B" ]; then
  B=$(ls -d /data/app/~~*/${PKG}-*/base.apk /data/app/${PKG}-*/base.apk 2>/dev/null | head -n 1)
fi

if [ -n "$B" ]; then
  OAT=""
  case "$B" in
    /data/app/*) OAT="$(dirname "$B")/oat/arm64" ;;
  esac
  for Z in $(pidof zygote64 2>/dev/null) $(pidof zygote 2>/dev/null) 1; do
    [ -d "/proc/$Z" ] || continue
    if [ -n "$OAT" ]; then
      nsenter -t "$Z" -m sh -c "umount -l '$OAT' 2>/dev/null; umount -l '$B' 2>/dev/null" 2>/dev/null
    else
      nsenter -t "$Z" -m sh -c "umount -l '$B' 2>/dev/null" 2>/dev/null
    fi
  done
fi

rm -f /data/local/tmp/expertraw_r8q.apk /data/local/tmp/expertraw_r8q.apk.tmp.*
P=$(pidof "$PKG" 2>/dev/null)
[ -n "$P" ] && kill -9 $P 2>/dev/null
exit 0
