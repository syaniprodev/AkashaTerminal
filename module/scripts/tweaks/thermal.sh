#!/system/bin/sh
# thermal.sh Ã¢â‚¬â€ thermal tweaks (bypass / vendor limit toggle), safe revert.
# MTK: /proc/driver/thermal/*, /sys/class/thermal/thermal_zone*/mode. Node names vary.
BASE=${AKASHA_BASE:-/data/adb/akasha}
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') thermal $*" >> "$BASE/log.txt"; }
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; return 0; }

all_zones() { for z in /sys/class/thermal/thermal_zone*/mode; do [ -f "$z" ] && echo "$z"; done; }

apply_hotplug() { # 1=disable thermal hotplug, 0=restore
  if [ "$1" = "1" ]; then
    for z in $(all_zones); do backup "$z"; setf "$z" disabled >/dev/null 2>&1; done
    f=/sys/kernel/thermal/ta_disable
    [ -f "$f" ] && { backup "$f"; setf "$f" 1; }
    log "thermal hotplug disabled"
  else
    for z in $(all_zones); do backup "$z"; setf "$z" enabled >/dev/null 2>&1; done
    f=/sys/kernel/thermal/ta_disable
    [ -f "$f" ] && { backup "$f"; setf "$f" 0; }
    log "thermal hotplug enabled"
  fi
  return 0
}

apply_limit() { # 1=force high limit (temp juggle off) / 0=stock
  if [ "$1" = "1" ]; then
    for t in /proc/driver/thermal/tzone*/../; do :; done
    for f in /proc/driver/thermal/trip0_temp /proc/driver/thermal/trip1_temp \
             /sys/class/thermal/thermal_zone0/trip_point_0_temp \
             /sys/class/thermal/thermal_zone0/trip_point_1_temp; do
      [ -f "$f" ] || continue
      backup "$f"; setf "$f" 95000 2>/dev/null
    done
    log "thermal limit raised (90000+ Ã¢â€ â€™ 95000mÃ‚Â°C, best-effort)"
  else
    for b in "$SD"/proc_driver_thermal_* "$SD"/sys_class_thermal_*trip*; do
      [ -f "$b" ] || continue
      f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
      cat "$b" > "$f" 2>/dev/null && log "restore $f"
    done
  fi
  return 0
}

op="$1"; id="$2"; shift 2
case "$id" in
  thermal.hotplug) [ "$op" = "apply" ] && apply_hotplug "$1" ;;
  thermal.limit)  [ "$op" = "apply" ] && apply_limit "$1" ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  apply_hotplug 0
  for b in "$SD"/sys_class_thermal_* "$SD"/proc_driver_thermal_* "$SD"/sys_kernel_thermal_*; do
    [ -f "$b" ] || continue
    f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
    cat "$b" > "$f" 2>/dev/null && log "restore $f"
  done
  rc=0
fi
exit $rc
