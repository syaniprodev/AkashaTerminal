#!/system/bin/sh
# network.sh Ã¢â‚¬â€ network tweaks (TCP congestion, MTU, private DNS, ECN, WiFi power save).
BASE=${AKASHA_BASE:-/data/adb/akasha}
SD="$BASE/backup"
mkdir -p "$SD" 2>/dev/null
log() { echo "$(date '+%Y-%m-%d %H:%M:%S') network $*" >> "$BASE/log.txt"; }
backup() { b="$SD/$(echo "$1" | tr '/' '_')"; [ -f "$b" ] || cat "$1" > "$b" 2>/dev/null; }
setf() { [ -e "$1" ] || { log "miss $1"; return 1; }; [ -w "$1" ] || { log "readonly $1"; return 1; }; echo "$2" > "$1" 2>/dev/null || { log "write fail $1"; return 1; }; log "set $1=$2"; return 0; }

apply_tcp() { # $1=cubic|bbr|reno
  a="$1"; avail=$(cat /proc/sys/net/ipv4/tcp_available_congestion_control 2>/dev/null)
  case " $avail " in *" $a "*) ;; *) log "tcp $a not available ($avail)"; return 1 ;; esac
  setf /proc/sys/net/ipv4/tcp_congestion_control "$a" || return 1
  log "congestion=$a"
  return 0
}

apply_ecn() { setf /proc/sys/net/ipv4/tcp_ecn "$1"; }
apply_mtu() { # $1 = MTU for default route interface
  mtu="$1"; case "$mtu" in ''|*[!0-9]*) return 1 ;; esac
  ifc=$(ip route 2>/dev/null | awk '/ default/ {print $5; exit}')
  [ -n "$ifc" ] || return 1
  ip link set dev "$ifc" mtu "$mtu" 2>/dev/null && log "mtu $ifc=$mtu" || return 1
}

apply_dns() { # $1 = host or "Otomatis"
  if [ "$1" = "Otomatis" ] || [ -z "$1" ]; then
    settings delete global private_dns_specifier >/dev/null 2>&1
    settings put global private_dns_mode off >/dev/null 2>&1
    log "dns auto"
  else
    settings put global private_dns_specifier "$1" >/dev/null 2>&1
    settings put global private_dns_mode hostname >/dev/null 2>&1
    log "dns hostname=$1"
  fi
  return 0
}

apply_saver() { # 1=on, 0=off Ã¢â‚¬â€ data saver global
  if [ "$1" = "1" ]; then settings put global data_saver_mode 1 >/dev/null 2>&1; else settings put global data_saver_mode 0 >/dev/null 2>&1; fi
  log "data_saver=$1"; return 0
}

apply_scan() { # 1=on (no throttling) 0=stock
  f=/proc/sys/net/ipv4/wifi_throttle
  if [ "$1" = "1" ]; then settings put global wifi_scan_throttle_enabled 0 >/dev/null 2>&1; else settings put global wifi_scan_throttle_enabled 1 >/dev/null 2>&1; fi
  log "scan_throttle=$1"; return 0
}

op="$1"; id="$2"; shift 2
case "$id" in
  net.tcp)        [ "$op" = "apply" ] && apply_tcp "$1" ;;
  net.ecn)        [ "$op" = "apply" ] && apply_ecn "$1" ;;
  net.mtu)        [ "$op" = "apply" ] && apply_mtu "$1" ;;
  net.dns)        [ "$op" = "apply" ] && apply_dns "$1" ;;
  net.saver)      [ "$op" = "apply" ] && apply_saver "$1" ;;
  net.scan)       [ "$op" = "apply" ] && apply_scan "$1" ;;
  net.wifi.owarm) log "wifi owarm $1 (vendor dependent, skip)" ;;
  *) [ "$op" = "apply" ] && { log "unknown $id"; exit 1; } ;;
esac
rc=$?
if [ "$op" = "revert" ]; then
  for b in "$SD"/proc_sys_net_*; do
    [ -f "$b" ] || continue
    f=$(echo "$b" | sed "s#^$SD/##; s#_#/#g")
    cat "$b" > "$f" 2>/dev/null && log "restore $f"
  done
  case "$id" in
    net.dns|net.saver|net.scan) apply_dns Otomatis; settings delete global data_saver_mode >/dev/null 2>&1 ;;
  esac
  rc=0
fi
exit $rc
