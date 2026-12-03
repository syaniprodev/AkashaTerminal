#!/system/bin/sh
# games.sh Ã¢â‚¬â€ per-game profiles (app profile in config/applist.json) + core boot flag.
# No daemon: akashactl reads applist and applies profile when the game is foreground (see service.sh poll).
BASE=${AKASHA_BASE:-/data/adb/akasha}
MODDIR=${0%/*}/../..
APPLIST="$MODDIR/config/applist.json"
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') games $*" >> "$BASE/log.txt"; }
cfg() { sed -n 's/.*"'"$2"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$1" 2>/dev/null | head -n 1; }
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; }

apply_boot() { # $1=1 on / 0 off Ã¢â‚¬â€ persisted flag only; service.sh reads it
  d="$BASE/config"; mkdir -p "$d"
  if [ "$1" = "1" ]; then : > "$d/boot_apply"; else rm -f "$d/boot_apply"; fi
  log "boot_apply=$1"
}

# profile block fields: cpuMin,cpuMax (pct), gpuMax (pct), gov, gpuGov
apply_pkg() { # $1=pkg Ã¢â€ â€™ apply its profile through cpu.sh/gpu.sh
  pkg="$1"; [ -n "$pkg" ] || return 1
  entry=$(tr -d '\n' < "$APPLIST" 2>/dev/null | grep -o "{[^{}]*\"pkg\"[[:space:]]*:[[:space:]]*\"$pkg\"[^{}]*}")
  [ -n "$entry" ] || { log "no profile for $pkg"; return 1; }
  # temporary file so cfg can read it
  tf="$BASE/config/_game.json"; echo "$entry" > "$tf"
  cmin=$(cfg "$tf" cpuMin); cmax=$(cfg "$tf" cpuMax); gmax=$(cfg "$tf" gpuMax)
  gov=$(cfg "$tf" gov); ggov=$(cfg "$tf" gpuGov)
  tw="$MODDIR/scripts/tweaks"
  [ -n "$cmax" ] && sh "$tw/cpu.sh" apply cpu.limit "$cmax" >/dev/null 2>&1
  [ -n "$gmax" ] && sh "$tw/gpu.sh" apply gpu.limit "$gmax" >/dev/null 2>&1
  [ -n "$gov" ]  && sh "$tw/cpu.sh" apply cpu.governor "$gov" >/dev/null 2>&1
  [ -n "$ggov" ] && sh "$tw/gpu.sh" apply gpu.governor "$ggov" >/dev/null 2>&1
  rm -f "$tf"
  log "game profile $pkg (cpu<=$cmax% gpu<=$gmax% gov=$gov)"
  return 0
}

apply_foreground() { # detect foreground pkg & apply its profile if listed
  cur=$(dumpsys activity activities 2>/dev/null | grep -m1 'mResumedActivity\|topResumedActivity' | sed -n 's/.*u0 \([a-zA-Z0-9._]*\)\/.*/\1/p')
  [ -n "$cur" ] || { log "no foreground"; return 1; }
  apply_pkg "$cur"
}

op="$1"; id="$2"; shift 2
case "$id" in
  core.boot_apply) [ "$op" = "apply" ] && apply_boot "$1" ;;
  game.profile)    [ "$op" = "apply" ] && apply_pkg "$1" ;;
  game.foreground) [ "$op" = "apply" ] && apply_foreground ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  tw="$MODDIR/scripts/tweaks"
  sh "$tw/cpu.sh" revert cpu.limit >/dev/null 2>&1
  sh "$tw/gpu.sh" revert gpu.limit >/dev/null 2>&1
  rc=0
fi
exit $rc
