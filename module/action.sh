#!/system/bin/sh
# Akasha Terminal — quick action (manager "Action" button / manual run): reset to defaults.
AK=/data/adb/akasha/scripts/akashactl
LOG=/data/adb/akasha/log.txt

[ -x "$AK" ] || exit 1

echo "[$(date)] action.sh: reset requested" >> "$LOG" 2>/dev/null
"$AK" reset
echo "[$(date)] action.sh: reset done, rc=$?" >> "$LOG" 2>/dev/null
echo 0 > /data/adb/akasha/bootcount 2>/dev/null
exit 0
