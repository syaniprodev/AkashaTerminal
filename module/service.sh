#!/system/bin/sh
# Akasha Terminal — late boot: sync data scripts, restore applied state, bump boot counter.
MODDIR=${0%/*}
AK_DATA=/data/adb/akasha
AK=$AK_DATA/scripts/akashactl
BC=$AK_DATA/bootcount

mkdir -p "$AK_DATA/config" "$AK_DATA/cache" "$AK_DATA/scripts"

# Self-heal: keep data scripts in sync with module copy
if [ -f "$MODDIR/scripts/akashactl" ]; then
  cp -f "$MODDIR/scripts/akashactl" "$AK/scripts/akashactl" 2>/dev/null
  chmod 0755 "$AK/scripts/akashactl" 2>/dev/null
  [ -d "$MODDIR/scripts/tweaks" ] && cp -rf "$MODDIR/scripts/tweaks/" "$AK/scripts/tweaks/" 2>/dev/null
  for f in registry.json conflicts.json applist.json; do
    [ -f "$AK_DATA/config/$f" ] || cp -f "$MODDIR/config/$f" "$AK_DATA/config/$f" 2>/dev/null
  done
  chmod 0755 "$AK/scripts/tweaks/"*.sh 2>/dev/null
fi

[ -x "$AK" ] || exit 0

# Restore persisted tweaks; count failed applies. Any failure bumps the boot counter
# (post-fs-data.sh auto-reverts at >= 3). Clean boot resets it.
FAIL=$("$AK" restore 2>/dev/null | sed -n 's/.*"rc":\([0-9]*\).*/\1/p' | head -n1)
case "$FAIL" in ''|*[!0-9]*) FAIL=1 ;; esac
if [ "$FAIL" -gt 0 ]; then
  C=$(cat "$BC" 2>/dev/null); case "$C" in ''|*[!0-9]*) C=0 ;; esac
  echo $((C + 1)) > "$BC"
  echo "[$(date)] service.sh: restore failed=$FAIL → bootcount=$((C + 1))" >> "$AK_DATA/log.txt" 2>/dev/null
else
  echo 0 > "$BC"
  echo "[$(date)] service.sh: state restored clean" >> "$AK_DATA/log.txt" 2>/dev/null
fi

# Per-game profile poller (no daemon config needed): runs only when the user
# enabled "apply at boot" (games.sh core.boot_apply → config/boot_apply flag).
# Applies the profile of the foreground game when it changes; 15s interval.
if [ -f "$AK_DATA/config/boot_apply" ] && ! pgrep -f "akasha.gamepoll" >/dev/null 2>&1; then
  sh -c 'while :; do
    sleep 15
    AK=/data/adb/akasha/scripts/akashactl
    [ -x "$AK" ] || exit 0
    [ -f /data/adb/akasha/config/boot_apply ] || exit 0
    cur=$(dumpsys activity activities 2>/dev/null | grep -m1 "mResumedActivity\|topResumedActivity" | sed -n "s/.*u0 \([a-zA-Z0-9._]*\)\/.*/\1/p")
    [ -n "$cur" ] || continue
    last=$(cat /data/adb/akasha/cache/fg.pkg 2>/dev/null)
    [ "$cur" = "$last" ] && continue
    echo "$cur" > /data/adb/akasha/cache/fg.pkg
    if tr -d "\n " < /data/adb/akasha/config/applist.json 2>/dev/null | grep -q "\"pkg\":\"$cur\""; then
      "$AK" apply game.foreground 1 >/dev/null 2>&1
    else
      "$AK" revert game.profile >/dev/null 2>&1
    fi
  done' &
  echo "[$(date)] service.sh: game poller started" >> "$AK_DATA/log.txt" 2>/dev/null
fi
exit 0
