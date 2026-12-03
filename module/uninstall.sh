#!/system/bin/sh
# Akasha Terminal — uninstall: revert every tweak to defaults before removing files.
AK=/data/adb/akasha/scripts/akashactl
AK_DATA=/data/adb/akasha
LOG=$AK_DATA/log.txt

if [ -x "$AK" ]; then
  echo "[$(date)] uninstall.sh: reverting all tweaks" >> "$LOG" 2>/dev/null
  "$AK" reset
fi

# Remove module data (state, scripts, configs, logs, boot counter, cache)
rm -rf "$AK_DATA"
exit 0
