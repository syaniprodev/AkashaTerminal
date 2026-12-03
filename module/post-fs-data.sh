#!/system/bin/sh
# Akasha Terminal — early boot: mount-independent prep + boot counter guard.
MODDIR=${0%/*}
AK=/data/adb/akasha/scripts/akashactl
BC=/data/adb/akasha/bootcount

[ -x "$AK" ] || exit 0

# Boot counter: if >= 3, previous applies likely failed repeatedly → revert all.
if [ -f "$BC" ]; then
  C=$(cat "$BC" 2>/dev/null)
  case "$C" in ''|*[!0-9]*) C=0 ;; esac
  if [ "$C" -ge 3 ]; then
    "$AK" reset >/dev/null 2>&1
    echo "[$(date)] post-fs-data: bootcount=$C → auto-revert all tweaks" >> /data/adb/akasha/log.txt 2>/dev/null
    echo 0 > "$BC"
  fi
fi
exit 0
