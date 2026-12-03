#!/system/bin/sh
# ramzram.sh Ã¢â‚¬â€ RAM/ZRAM tweaks (zram size, algorithm, swappiness, vfs cache, swapfile).
BASE=${AKASHA_BASE:-/data/adb/akasha}
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') ramzram $*" >> "$BASE/log.txt"; }
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; }
getprop_s() { getprop "$1" 2>/dev/null; }
zramd() {
  for d in /sys/block/zram0 /dev/block/zram0; do [ -d "$d" ] && { echo "$d"; return; }; done
  echo /sys/block/zram0
}

apply_size() { # $1=MB
  mb="$1"; case "$mb" in ''|*[!0-9]*) return 1 ;; esac
  d=$(zramd)
  # swapoff existing so reset works, then reset + set disksize
  swapoff /dev/block/zram0 2>/dev/null
  [ -f "$d/reset" ] && echo 1 > "$d/reset" 2>/dev/null
  setf "$d/disksize" "$(( mb * 1024 * 1024 ))" || return 1
  mkswap /dev/block/zram0 >/dev/null 2>&1 && swapon /dev/block/zram0 && log "zram active $mb MB" || log "swapon fail"
  return 0
}

apply_alg() { # $1=algorithm (must be in comp_algorithm list)
  d=$(zramd); a="$1"; [ -n "$a" ] || return 1
  avail=$(cat "$d/comp_algorithm" 2>/dev/null)
  case "[$avail]" in *"$a"*|*"[$a]"*) ;; esac
  if [ -f "$d/reset" ]; then echo 1 > "$d/reset" 2>/dev/null; fi
  setf "$d/comp_algorithm" "$a"
}

apply_vm() { # $1=file $2=value
  f="/proc/sys/vm/$1"; [ -f "$f" ] || return 1
  backup "$f"; setf "$f" "$2"
}

# ---------- swapfile ----------
make_swapfile() { # $1 = MB
  mb="$1"; case "$mb" in ''|*[!0-9]*) return 1 ;; esac
  sf="/data/local/tmp/akasha.swp"
  [ -f "$sf" ] || dd if=/dev/zero of="$sf" bs=1048576 count="$mb" 2>/dev/null || return 1
  chmod 600 "$sf"; mkswap "$sf" >/dev/null 2>&1 && swapon "$sf" && log "swapfile on $mb MB" || return 1
  return 0
}
kill_swapfile() {
  sf="/data/local/tmp/akasha.swp"
  swapoff "$sf" 2>/dev/null
  rm -f "$sf" 2>/dev/null
  log "swapfile off"
}

clean() {
  # clean RAM: drop caches once, keep whitelist apps (UI-side whitelist)
  sync
  setf /proc/sys/vm/drop_caches 1 || true
  log "clean RAM (drop_caches)"
  return 0
}

op="$1"; id="$2"; shift 2
case "$id" in
  zram.size)      [ "$op" = "apply" ] && apply_size "$1" ;;
  zram.alg)       [ "$op" = "apply" ] && apply_alg "$1" ;;
  zram.first)     log "zram_first (priority hint only) $1" ;;
  vm.swappiness)  [ "$op" = "apply" ] && apply_vm swappiness "$1" ;;
  vm.vfs_cache)   [ "$op" = "apply" ] && apply_vm vfs_cache_pressure "$1" ;;
  swapfile.size)  [ "$op" = "apply" ] && make_swapfile "$1" ;;
  swapfile.on)    case "$1" in 1|on|true) make_swapfile 2048 ;; *) kill_swapfile ;; esac ;;
  ram.clean)      [ "$op" = "apply" ] && clean ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  case "$id" in
    zram.size|zram.alg) [ -f "$(zramd)/reset" ] && echo 1 > "$(zramd)/reset" 2>/dev/null; mkswap /dev/block/zram0 >/dev/null 2>&1; swapon /dev/block/zram0 ;;
    swapfile.on) kill_swapfile ;;
    *) for b in "$SD"/proc_sys_vm_*; do [ -f "$b" ] || continue; f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g"); cat "$b" > "$f" 2>/dev/null && log "restore $f"; done ;;
  esac
  rc=0
fi
exit $rc
