#!/system/bin/sh
# cpu.sh Ã¢â‚¬â€ CPU tweaks (governor, iosched, limit, per-cluster freq clamp, core on/off).
# rewrite of README tweak paths Ã¢â‚¬â€ NOT copied from other modules.
# targets: Helio G100 = cluster0 cpu0-1 (A76) / cluster1 cpu2-7 (A55). Other kernels: best-effort.
BASE=${AKASHA_BASE:-/data/adb/akasha}
STATE="$BASE/config/state.json"
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') cpu $*" >> "$BASE/log.txt"; }
cfg() { sed -n 's/.*"'"$2"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1; }

cpu0() { echo /sys/devices/system/cpu/cpu0; }
cpu4() { echo /sys/devices/system/cpu/cpu4; }

# pick a policy node: $1 = cluster (a76|a55)
policy() {
  case "$1" in
    a76) for p in /sys/devices/system/cpu/cpufreq/policy0 /sys/devices/system/cpu/cpu0/cpufreq; do [ -d "$p" ] && { echo "$p"; return; }; done ;;
    a55) for p in /sys/devices/system/cpu/cpufreq/policy4 /sys/devices/system/cpu/cpu4/cpufreq /sys/devices/system/cpu/cpufreq/policy2 /sys/devices/system/cpu/cpu2/cpufreq; do [ -d "$p" ] && { echo "$p"; return; }; done ;;
  esac
  echo ""
}

backup() { # $1 = file
  f="$1"; b="$SD/$(echo "$f" | tr '/' '_')"
  [ -f "$b" ] || cat "$f" > "$b" 2>/dev/null
}
restore() {
  f="$1"; b="$SD/$(echo "$f" | tr '/' '_')"
  if [ -f "$b" ]; then cat "$b" > "$f" 2>/dev/null; log "restore $f"; else log "restore skip (no backup) $f"; fi
}

setf() { # $1=file $2=value Ã¢â‚¬â€ write only if writable, else soft-fail
  [ -e "$1" ] || { log "miss $1"; return 1; }
  [ -w "$1" ] || { log "readonly $1"; return 1; }
  echo "$2" > "$1" 2>/dev/null || { log "write fail $1=$2"; return 1; }
  log "set $1=$2"; return 0
}

# -------- sub-tweaks --------
apply_governor() {
  g="$1"
  for c in a76 a55; do
    p=$(policy "$c"); [ -n "$p" ] || continue
    [ -f "$p/governor" ] && { backup "$p/governor"; setf "$p/governor" "$g"; }
  done
}

apply_iosched() {
  s="$1"
  for b in /sys/block/mmcblk0 /sys/block/sda /sys/block/sdb /sys/block/dm-0; do
    [ -f "$b/queue/scheduler" ] || continue
    backup "$b/queue/scheduler"
    setf "$b/queue/scheduler" "$s" || true
    f="$b/queue/iosched/fifo_batch"
    [ -f "$f" ] && { backup "$f"; setf "$f" 4; }
  done
  return 0
}

apply_limit() { # pct 10..100 Ã¢â€ â€™ clamp max/min across both clusters proportionally
  p="$1"
  [ "$p" -ge 10 ] 2>/dev/null || p=100
  [ "$p" -le 100 ] 2>/dev/null || p=100
  for c in a76 a55; do
    pol=$(policy "$c"); [ -n "$pol" ] || continue
    mx=$(cat "$pol/cpuinfo_max_freq" 2>/dev/null); mn=$(cat "$pol/cpuinfo_min_freq" 2>/dev/null)
    [ -n "$mx" ] && [ "$mn" -gt 0 ] 2>/dev/null || continue
    tgt=$(( mx * p / 100 ))
    [ "$tgt" -lt "$mn" ] && tgt=$mn
    f="$pol/scaling_max_freq"
    [ -f "$f" ] && { backup "$f"; setf "$f" "$tgt"; }
  done
}

apply_freq() { # $1=cluster $2=min|max $3=freq
  pol=$(policy "$1"); [ -n "$pol" ] || { log "no policy $1"; return 1; }
  case "$2" in
    min) f="$pol/scaling_min_freq" ;;
    max) f="$pol/scaling_max_freq" ;;
    *) log "bad freq op $2"; return 1 ;;
  esac
  [ -f "$f" ] || { log "miss $f"; return 1; }
  backup "$f"; setf "$f" "$3"
}

# composite value "min X max Y" / "min A max B min B..." → apply each pair in order
apply_freq_seq() { # $1=cluster, $@=pairs
  c="$1"; shift
  rc=0
  while [ $# -ge 2 ]; do apply_freq "$c" "$1" "$2" || rc=1; shift 2; done
  return $rc
}

apply_core() { # $1=1..8 $2=0|1
  n="$1"; on="$2"
  idx=$((n-1))
  d="/sys/devices/system/cpu/cpu$idx"
  [ -d "$d" ] || { log "no cpu$idx"; return 1; }
  [ "$idx" -eq 0 ] && return 0   # cpu0 never off
  base="$BASE/config/online_$idx"
  if [ "$on" = "1" ]; then
    echo 1 > "$d/online" 2>/dev/null || log "online fail cpu$idx"
  else
    # don't kill every core of a cluster
    case "$idx" in 1|2|3) keep=1 ;; *) keep=4 ;; esac
    k=$(cat "$d/../cpu$keep/online" 2>/dev/null || echo 1)
    [ "$k" = "0" ] && { log "refuse off cpu$idx (cpu$keep down)"; return 1; }
    echo 0 > "$d/online" 2>/dev/null || log "offline fail cpu$idx"
  fi
  return 0
}

# -------- dispatch --------
op="$1"; id="$2"; shift 2
case "$id" in
  cpu.governor)    [ "$op" = "apply" ] && apply_governor "$1" ;;
  cpu.iosched)     [ "$op" = "apply" ] && apply_iosched "$1" ;;
  cpu.limit)       [ "$op" = "apply" ] && apply_limit "$1" ;;
  cpu.freq.a76)    [ "$op" = "apply" ] && apply_freq_seq a76 "$@" ;;
  cpu.freq.a55)    [ "$op" = "apply" ] && apply_freq_seq a55 "$@" ;;
  cpu.core)        [ "$op" = "apply" ] && { rc=0; while [ $# -ge 2 ]; do apply_core "$1" "$2" || rc=1; shift 2; done; } ;;
  cpubw.freq)      log "cpubw via devfreq best-effort (skip) $*" ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?

# revert: restore every backed-up cpu node
if [ "$op" = "revert" ]; then
  for b in "$SD"/sys_devices_system_cpu_*; do
    [ -f "$b" ] || continue
    f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
    cat "$b" > "$f" 2>/dev/null && log "restore $f"
  done
  rc=0
fi
exit $rc
