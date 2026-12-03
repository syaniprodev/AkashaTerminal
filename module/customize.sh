#!/system/bin/sh
# Akasha Terminal — installer script (Magisk-format; runs on KSU/Magisk/APatch)

AK_DATA=/data/adb/akasha

ui_print() { echo "$1"; }
abort() { ui_print "$1"; exit 1; }

[ -f "$MODDIR/module.prop" ] || MODDIR=$(dirname "$0")
ui_print "- Akasha Terminal: installing to $MODDIR"

# Executables + perms
set_perm_recursive() {
  find "$1" -type d -exec chmod 0755 {} \; 2>/dev/null
  find "$1" -type f -exec chmod "$2" {} \; 2>/dev/null
  chown -R root:root "$1" 2>/dev/null
}
set_perm_recursive "$MODDIR/scripts" 0755
chmod 0755 "$MODDIR/service.sh" "$MODDIR/post-fs-data.sh" "$MODDIR/action.sh" "$MODDIR/uninstall.sh" 2>/dev/null

# Mutable data dir (survives module updates; removed by uninstall.sh)
mkdir -p "$AK_DATA/config" "$AK_DATA/scripts"
# Scripts: always refresh from module (updates ship new tweak logic)
cp -f "$MODDIR/scripts/akashactl" "$AK_DATA/scripts/akashactl"
cp -rf "$MODDIR/scripts/tweaks" "$AK_DATA/scripts/"
chmod 0755 "$AK_DATA/scripts/akashactl" "$AK_DATA/scripts/tweaks/"*.sh 2>/dev/null
# Default configs: copy only when missing (user edits survive updates)
for f in registry.json conflicts.json applist.json; do
  [ -f "$AK_DATA/config/$f" ] || cp -f "$MODDIR/config/$f" "$AK_DATA/config/$f" 2>/dev/null
done
[ -f "$AK_DATA/config/state.json" ] || echo '{}' > "$AK_DATA/config/state.json"

# Conflict scan report at install time
"$AK_DATA/scripts/akashactl" conflicts 2>/dev/null | head -c 2000 >> "$AK_DATA/log.txt" 2>/dev/null
echo "[$(date)] customize.sh: installed, module dir=$MODDIR" >> "$AK_DATA/log.txt" 2>/dev/null

ui_print "- Done. Use the Akasha Terminal APK (hyv.akasha.terminal) to control tweaks."
exit 0
