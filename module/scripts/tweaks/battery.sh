#!/system/bin/sh
# battery.sh Ã¢â‚¬â€ charging tweaks (bypass charging, auto cut-off / charge limit).
# MTK: /sys/class/power_supply/battery/* and /sys/class/power_supply/ac/*. Node names vary per kernel.
BASE=${AKASHA_BASE:-/data/adb/akasha}
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') battery $*" >> "$BASE/log.txt"; }
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; return 0; }
BAT=/sys/class/power_supply/battery
AC=/sys/class/power_supply/ac

toggle() { # $1=on|off (0/1) $2... candidate node paths
  on="$1"; shift
  for f in "$@"; do
    [ -f "$f" ] || continue
    if [ "$on" = "1" ]; then
      case "$f" in
        *enable*|*input_suspend*) v=0 ;;   # 0 = allow/enable
        *disable*) v=1 ;;
        *) v=1 ;;
      esac
    else
      case "$f" in
        *enable*|*input_suspend*) v=1 ;;
        *disable*) v=0 ;;
        *) v=0 ;;
      esac
    fi
    backup "$f"; setf "$f" "$v" && return 0
  done
  return 1
}

apply_bypass() { # $1=1 on / 0 off
  if [ "$1" = "1" ]; then
    toggle 1 "$AC/input_suspend" "$BAT/charge_disable" "$AC/enable" "$BAT/input_suspend" \
      /sys/class/power_supply/usb/input_suspend /proc/mtk_pe/stop_charging
  else
    toggle 0 "$AC/input_suspend" "$BAT/charge_disable" "$AC/enable" "$BAT/input_suspend" \
      /sys/class/power_supply/usb/input_suspend
  fi
}

apply_cutoff() { # $1=percent Ã¢â‚¬â€ 100 / off = full
  p="$1"; case "$p" in ''|*[!0-9]*) return 1 ;; esac
  for f in "$BAT/charge_limit" "$BAT/charge_full_design" "$BAT/constant_charge_current_max"; do
    if [ -f "$f" ]; then backup "$f"; setf "$f" "$p" 2>/dev/null; fi
  done
  # MTK misc: daemon persists limit for stock chargers via temp trick
  f="$BAT/charging_enabled"
  [ -f "$f" ] && { backup "$f"; setf "$f" 1; }
  log "cutoff limit=$p (stock kernel may ignore)"
  return 0
}

op="$1"; id="$2"; shift 2
case "$id" in
  bat.bypass) [ "$op" = "apply" ] && apply_bypass "$1" ;;
  bat.cutoff) [ "$op" = "apply" ] && apply_cutoff "$1" ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  for b in "$SD"/sys_class_power_supply_*; do
    [ -f "$b" ] || continue
    f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
    cat "$b" > "$f" 2>/dev/null && log "restore $f"
  done
  rc=0
fi
exit $rc
