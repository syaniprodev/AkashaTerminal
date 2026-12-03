#!/system/bin/sh
# gpu.sh Ã¢â‚¬â€ Mali-G57 tweaks (freq clamp, governor, limit pct).
# Nodes: /sys/devices/platform/<soc>:mali or /sys/class/devfreq/*mali* (kernel dependent).
BASE=${AKASHA_BASE:-/data/adb/akasha}
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') gpu $*" >> "$BASE/log.txt"; }

mgov() { # find gpu devfreq dir
  for d in /sys/class/devfreq/*mali* /sys/devices/platform/soc/*/*mali*/devfreq/*mali*; do
    [ -d "$d" ] && { echo "$d"; return; }; done
  echo ""
}
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; }

apply_freq() { # $1=min|max $2=freq
  d=$(mgov); [ -n "$d" ] || { log "no gpu devfreq"; return 1; }
  case "$1" in
    min) f="$d/min_freq" ;;
    max) f="$d/max_freq" ;;
    *) log "bad op $1"; return 1 ;;
  esac
  [ -f "$f" ] || { log "miss $f"; return 1; }
  backup "$f"; setf "$f" "$2"
}

apply_governor() {
  d=$(mgov); [ -n "$d" ] || return 1
  f="$d/governor"; [ -f "$f" ] || return 1
  backup "$f"; setf "$f" "$1"
}

apply_limit() { # pct Ã¢â€ â€™ max_freq scaled
  p="$1"; [ "$p" -ge 10 ] 2>/dev/null || p=100; [ "$p" -le 100 ] 2>/dev/null || p=100
  d=$(mgov); [ -n "$d" ] || return 1
  mx=$(cat "$d/max_freq" 2>/dev/null)
  [ -n "$mx" ] || return 1
  # resolve ceiling from freq table when present
  av=$(cat "$d/available_frequencies" 2>/dev/null)
  if [ -n "$av" ]; then
    top=$(echo "$av" | tr ' ' '\n' | sort -n | tail -n 1)
    tgt=$(( top * p / 100 ))
    best=0
    for fr in $av; do [ "$fr" -le "$tgt" ] && [ "$fr" -gt "$best" ] && best=$fr; done
    [ "$best" -gt 0 ] && mx=$best
  fi
  f="$d/max_freq"; backup "$f"; setf "$f" "$mx"
}

op="$1"; id="$2"; shift 2
case "$id" in
  gpu.freq)     [ "$op" = "apply" ] && { rc=0; while [ $# -ge 2 ]; do apply_freq "$1" "$2" || rc=1; shift 2; done; } ;;
  gpu.governor) [ "$op" = "apply" ] && apply_governor "$1" ;;
  gpu.limit)    [ "$op" = "apply" ] && apply_limit "$1" ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  for b in "$SD"/sys_*mali*; do
    [ -f "$b" ] || continue
    f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
    cat "$b" > "$f" 2>/dev/null && log "restore $f"
  done
  rc=0
fi
exit $rc
