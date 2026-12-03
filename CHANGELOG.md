# CHANGELOG — Akasha Terminal

## Tasks 1–8 (plan AZenith) — implementasi modul + APK — 30/11/2026
Rujukan: plan `C:\Users\User\.local\share\kilo\plans\1796050152040-akasha-root-module-apk-plan.md`. Kebiasaan snapshot dihentikan; semua perubahan dicatat di sini.

### webroot/index.html (asal verbatim: `akasha-terminal (new claude).html`) — tambahan mode real
- `<head>`: tambah `<script src="bridge.js"></script>` sebelum `<style>` (sebelum script utama).
- Sebelum `function tick(){`: tambah `const REAL=!!(window.AK&&window.AK.real),AK=window.AK;` + `tickReal(st)` (render metrik real memakai setter yang sama: setText/setBar/setTemp/spark/push/H/DOM; pemetaan: status JSON akashactl → S/H).
- `tick()`: tambah hook `if(REAL){tickReal(AK.status());return}` di awal — jalur simulasi tidak diubah.
- `runApply()`: hapus akhiran "(simulasi)" saat REAL; tambah `if(REAL)AKapplyKeys(ch)` + fungsi `AKapplyKeys` (map UI keys → registry id via `AK.mapKeys`/`AK.apply`, log per-id hasil akashactl).
- Inisialisasi: saat REAL → `ROOT=AK.root()?1:0`, `AK.start(1000)` (poll status 1 dtk, pause saat tab hidden), log "data real", scan `AK.conflicts()` → log warn + notify; sim mode log tetap "(data simulasi)"/"Root terdeteksi (demo)".
- Rationale: UI agnostic data source; sim mode (browser/non-root) berperilaku persis prototipe.

### webroot/bridge.js (baru)
- Deteksi `window.AkashaBridge` → mode real; tanpa → sim. `window.AK`: poll `akashactl status` (cache, 1 dtk, pause saat hidden), `mapKeys` (UI key → registry id + composite args), `apply`, `revert`, `conflicts`, `exportLog`, `rootStatus`. (Dikembangkan bersama sesi lain; versi final pakai registry id coarse-grained: `cpu.freq.a76`, `cpu.core`, `gpu.freq`, dst.)

### module/scripts/akashactl (glue edits atas kerja sesi lain)
- Tambah perintah `reset` (alias `revert-all`) — dipakai `action.sh`/`post-fs-data.sh`/`uninstall.sh` (original: hanya `revert-all`; updated: `reset) cmd_revert_all ;;` + usage).
- Composite state merge (original: `state_set "$id" "$val"` — apply "min 800" lalu "max 2200" pada id sama menimpa state; updated: `is_comp`+`comp_merge`+`state_get_pair` — id komposit `cpu.freq.*`/`gpu.freq`/`cpubw.freq`/`cpu.core` merge arg sehingga restore boot mendapat nilai lengkap "min X max Y" / bitmap 8 core).
- `cmd_status`: unit fix `volt` µV→V, `current` µA→mA (abs), tambah `temp.bat`, `net.dbm` (/proc/net/wireless), `gpu.u` (devfreq load best-effort), `ram.swapfile` (/proc/swaps) — original hanya volt/current mentah, tanpa temp.bat/net/swapfile.
- Rationale: kontrak status JSON = konsumsi `tickReal`; restore harus berputar penuh (round-trip).

### module/scripts/tweaks/cpu.sh, gpu.sh (glue edits)
- `cpu.freq.a76/a55`: `apply_freq_seq` — proses pasangan (min|max) berurutan (original: hanya pasangan pertama yang dipakai).
- `cpu.core`/`gpu.freq`: loop pasangan arg (original: satu pasangan per panggilan).
- Rationale: konsisten dengan value komposit dari state (restore boot).

### module/customize.sh (glue edits)
- Init state `[]` → `{}` (format state akashactl = object).
- Copy scripts/tweaks SELALU saat install/update (original: hanya bila folder belum ada → tweak lama tidak ter-update).

### module/service.sh (glue edits)
- Parse hasil restore: `"failed":` → `"rc":` (sesuai output `cmd_restore`); fallback gagal bila parse kosong.
- Tambah per-game poller ringan (hanya bila `config/boot_apply` ada, interval 15 dtk, apply profil saat foreground = game di applist.json, revert profil saat keluar).

### Validasi (semua hijau)
- `bash -n`: 13 script modul OK. `node --check`: bridge.js + JS index.html OK.
- akashactl (Git Bash, AKASHA_BASE temp): `list`, `get`, `conflicts`, `status` (JSON valid), `reset` OK; unit `comp_merge`/`state_get_pair`: freq seed/update/minfix, core seed/update, empty merge semua benar.
- jsdom sim mode: tick 2× dtk — cpu.u 17, cpu.f1 1250, gpu.u 51, ram.g 3.61, z.t 870/2048·2.1×, bat 78, ma 4299, up live. ERRORS: (none). Perilaku = prototipe.
- jsdom real mode (mock AkashaBridge): cpu.f1 1804 (real), gpu.f 620, z.alg LZO-RLE, ma 2150, volt 4,020, up 2j 2m; apply → exec `akashactl apply cpu.freq.a76 min 800` / `max 2000` / `apply cpu.core 3 0` / `apply zram.alg zstd`. ERRORS: (none).

### Belum (menunggu device/CI)
- Build CI pertama (push → GitHub Actions); flash device KSU: metrik real, apply clamp CPU, revert, uninstall bersih.
- Konflik fitur antar modul referensi: menunggu path modul dari user (tidak memblokir).

## Fase baru: MODUL ROOT + APK (model AZenith) — 30/11/2026
- AGENTS.md diupdate: fase `UI PROTOTYPE ONLY` → `MODUL ROOT + APK (AZenith model)`.
- Rationale: user menetapkan plan implementasi (source of truth: `C:\Users\User\.local\share\kilo\plans\1796050152040-akasha-root-module-apk-plan.md`). Deliverable: module KernelSU (format Magisk, shell scripts only) + APK standalone `hyv.akasha.terminal` + GitHub Actions CI.
- Praktik snapshot HTML DIHENTIKAN (keputusan user): tidak lagi menyimpan salinan per sesi; edit langsung file target + catat di sini. Snapshot lama tidak dihapus.
- Sumber UI `webroot/index.html` = `akasha-terminal (new claude).html` (verbatım, pilihan user 30/11/2026; plan lama menyebut `file03.13-30112026.html`).
- Referensi fase: plan menetapkan urutan tasks 1–8 (AGENTS.md → webroot+bridge.js → android/ → CI → module/ → tweaks → mode real UI → keselamatan boot).

### Task 4 — CI (`.github/workflows/build.yml`)
- Original (pack + upload step): `cp … app-debug.apk "$out/akasha-terminal-debug.apk"` lalu `(cd module && zip -qr "../$out/akasha-module.zip" .)` lalu loop `sha256sum`, `ls -la`.
- Updated: sebelum zip tambah guard `test -f module/module.prop` dan `test -d module/META-INF` (gagal jelas bila modul Magisk belum ada); `chmod +x module/*.sh` dan `find module/scripts -type f -exec chmod +x {} \;` (script root wajib executable di zip); `unzip -l` verifikasi isi zip; sidecar `.sha256` tetap per file. Upload artifact tidak berubah.
- Rationale: zip modul Magisk harus punya `META-INF` + script executable; guard mencegah artifact zip rusak tanpa peringatan. Dipilih `exit 1` + `::error::` daripada skip senyap.
- Verifikasi: YAML parse OK (`yaml.safe_load` → `jobs: ['build']`). Build APK tidak dijalankan lokal (java/gradle absen — sesuai plan tanpa SDK lokal); validasi penuh di GitHub Actions.
- Catatan: CI akan merah sampai task 5 membuat `module/module.prop` + `module/META-INF` (guard disengaja).

### Task 5 — module/ skeleton (baru, tanpa original)
- Files: `module/module.prop` (id `akasha_terminal`, author placeholder `hyv`), `module/META-INF/com/google/android/updater-script` (`#MAGISK`), `customize.sh` (SKIPUNZIP=0, unzip, perms 0755 script, buat `/data/adb/akasha/{config,state.json,log.txt}`, scan konflik install-time informasional), `post-fs-data.sh` (kosong — semua tweak di service, boot aman), `service.sh` (restore state + BOOTCOUNT: gagal ≥3 → `revert-all` + log, counter reset saat sukses), `action.sh` (reset default), `uninstall.sh` (`revert-all` + hapus state/bootcount, log disimpan), `config/conflicts.json` (azenith, uperf, thermal_disabler — placeholder perilaku, bukan hasil reverse-engineering), `config/registry.json` (kosong, diisi task 6), `scripts/akashactl`.
- `akashactl`: perintah `status|list|get|apply|revert|revert-all|restore|conflicts|export-log|log`, JSON single-line stdout, state flat key-value di `state.json`, registry lookup per field (`id`, `risk`, `page`, `default`), dispatch `apply/revert` ke `scripts/tweaks/<kategori>.sh` (handler dibuat task 6), log ke `log.txt` per aksi. `BASE` overridable via `AKASHA_BASE` env (testability; produksi default `/data/adb/akasha`).
- Rationale: satu entry point sesuai plan; app tak pernah tulis sysfs langsung; boot-count pattern dari plan §Keselamatan boot; `post-fs-data.sh` sengaja no-op agar tweak rusak tak pernah blok mount stage.
- Verifikasi (Git sh, Windows): `status` JSON valid (nilai guard 0 saat node sysfs tak ada), `apply` → state.json terisi + log tercatat, `get`, `restore` (re-apply value non-kosong), `revert` (value → `""`, handler tetap dijalankan untuk tulis default), `revert-all`, `conflicts` (scan `/data/adb/modules` disimulasikan kosong), `export-log` (device data, tanggal, log). Handler stub `tweaks/cpu.sh` dipakai di test, tidak masuk repo. Bug diperbaiki saat test: `state_set` sed append (sebelumnya hasil JSON rusak), path REG/TWEAKS salah direktori (`scripts/scripts`), metrik kosong → JSON invalid.

### Task 6 — Tweaks + registry (original vs updated)

**`module/scripts/akashactl`** (rewrite internal, original task 5 = versi sed-only)
- Original: `state_set` pakai `sed -i` pada file JSON; `reg_field` regex `grep -o '{…}'`; `state.json` value tak di-escape; `apply <id> <val>` hanya satu argumen.
- Updated: helper awk `reg_ids`/`reg_field`/`state_get` + `state_set`/`state_del` yang menulis ulang JSON lengkap (escape `\` `"` tab via `jesc`); `apply` menerima `arg...` (argv gabung → `shift; cmd_apply "$@"`); `status` mengeluarkan skema yang dibaca `tickReal` (`cpu.cores[i].{on,f,u}`, `temp.{cpu,gpu}`, `bat.{level,current,volt,charging}`, `ram.{total,used,zram}`, `sto`, `up`); `export-log` menyalin ke `/sdcard/Download/akasha-terminal-log.txt` lalu path di JSON.
- Rationale: registry & state makin besar (31 tweak) → sed tak reliabel; JSON harus valid walau value berisi spasi (mis. `min 900`, `dns.google`); skema status disamakan dengan UI mode real yang sudah ada.

**`module/config/registry.json`** (original: `{"tweaks":[]}`)
- Updated: 31 entri CPU→GPU→RAM/ZRAM→Battery→Network→Thermal→Per-game, tiap entri `id,risk,page,default,handler`.
- Rationale: urutan sesuai plan task 6; `handler` = nama file di `scripts/tweaks/` (dispatch `id` prefix sebelum titik pertama).

**`module/scripts/tweaks/*.sh`** (baru: cpu, gpu, ramzram, battery, network, thermal, games)
- Reimplementasi dari nol (bukan salin modul lain). Pola sama: `backup()` node asli ke `/data/adb/akasha/backup/<path dengan /→_>`, `setf()` cek exist+writable sebelum tulis, `revert` mengembalikan semua backup kategori, node absen → log + `return 1` (tak crash).
- CPU: governor, iosched, limit pct, clamp per cluster `cpu.freq.a76|a55` (`min|max <freq>`), core on/off (`cpu.core <n> <0|1>`, tolak offline semua core cluster).
- GPU: devfreq `*mali*` min/max/governor, `gpu.limit` pct → freq terdekat dari `available_frequencies`.
- RAM/ZRAM: `zram.size` MB (reset+disksize+mkswap+swapon), `zram.alg` (cek `comp_algorithm`), swapfile `/data/local/tmp/akasha.swp`, `vm.swappiness`, `vm.vfs_cache_pressure`, `ram.clean` (drop_caches).
- Battery: `bat.bypass` (input_suspend/enable/charge_disable), `bat.cutoff` (charge_limit best-effort).
- Network: `net.tcp` (cek `tcp_available_congestion_control`), `net.ecn`, `net.mtu` (iface default route), `net.dns` (settings private_dns_mode/specifier), `net.saver`, `net.scan`.
- Thermal: `thermal.hotplug` (thermal_zone*/mode), `thermal.limit` (trip point 95 °C m°C best-effort).
- Games: `game.profile <pkg>` membaca `config/applist.json`, memanggil cpu/gpu handler; `game.foreground` deteksi via `dumpsys activity`; `core.boot_apply`.

**`module/config/applist.json`** (baru): 3 game contoh (ML, CODM, Genshin), field `pkg,label,cpuMin,cpuMax,gpuMax,gov,gpuGov`.

**`module/service.sh`** (original: langsung restore state)
- Updated: tambah `mkdir -p /data/adb/akasha/scripts`, symlink `akashactl`, `chmod` script+handler sebelum restore.
- Rationale: APK memanggil `/data/adb/akasha/scripts/akashactl` (path su shell non-login); symlink dipasang tiap boot agar tetap valid setelah upgrade modul.

**`module/customize.sh`**: tambah `chmod 0755 scripts/tweaks/*.sh`.

### Task 7 — Mode real di UI
- `webroot/bridge.js` (rebuild, original: MAP flat→id + `mapKeys(keys,P,A)` + arg tunggal, tanpa cache status)
  - Updated: MAP dengan `arg builder` (`['min',freq]`, `['n',0|1]`), `mapKeys(keys,P)` (tanpa `A`), `apply` membangun `apply <id> <arg...>`, tambah `revert`, `exportLog`, `cleanRam` (su), `setPeriod`, cache `last` + `errs` (dipakai `tickReal`).
  - Rationale: `akashactl` kini butuh argumen multi-word untuk clamp/core/freq; `mapKeys` versi lama mengirim `value` tunggal.
- `webroot/index.html`
  - Original: `AK.mapKeys(keys,P,A)`; `setIvl` tanpa hook bridge; root toggle manual walau device non-root.
  - Updated: `AK.mapKeys(keys,P)`; `setIvl` memanggil `AK.setPeriod` di mode real; guard root-toggle: saat `REAL` dan `!AK.root()` → tolak toggle + toast "Akses root tidak tersedia di perangkat ini.".
  - Rationale: buang param usang; interval polling real mengikuti pilihan Settings; root badge tak boleh bisa dipalsukan di device non-root (risky tweak wajib terblokir).
- Bug diperbaiki saat test: dispatch handler memakai prefix `id` sebelum titik (`cpu.core` → `cpu`, `net.dns` → `net` tak ada file, `game.profile` → `game`) — diperbaiki: `akashactl` kini membaca field `handler` di registry (fallback prefix); handler `revert` untuk sub-tweak yang tak punya aksi sendiri dulu `exit 1` fatal → kini hanya gagal bila `op=apply` (revert selalu sukses, restore backup dilakukan di blok revert).
- Verifikasi: `sh -n` semua script (Git dash) lolos; `akashactl status|list|get|apply|revert|revert-all|conflicts` dijalan lokal `AKASHA_BASE=<tmp>` → JSON valid, state.json round-trip bersih (`{}` setelah revert-all), log tercatat; argumen multi-kata (`cpu.core 3 0`, `game.profile <pkg>`, `cpu.freq.a76 min 900`) terkirim utuh. Node sysfs Windows tak ada → apply gagal-log (perilaku skip sesuai plan). Device test (flash + APK) belum.

### Task 8 — Keselamatan boot + konflik (MODUL)
- `service.sh`: boot counter `bootcount` di `/data/adb/akasha/`; gagal ≥3 boot apply state → `revert-all` + log warning, counter di-reset. `uninstall.sh`: `revert-all` + hapus `state.json`/`bootcount` (log tetap). `action.sh`: reset ke default (KSU Execute). `akashactl conflicts`: scan `/data/adb/modules/` vs `config/conflicts.json` (azenith, uperf, thermal_disabler). `customize.sh`: scan konflik install-time informasional + `ui_print`.
- Rationale: pola AZenith BOOTCOUNT sesuai plan §Keselamatan boot; berhasil dijalankan lebih awal (task 5) sehingga CI guard task 4 berlaku.

### Task 10 — Validasi (sim mode + sh syntax + struktur CI) — 30/11/2026, 23:29 WIB
- Tanpa perubahan kode; hanya pengujian. Snapshot validasi: `module/` versi 23:27–23:29 WIB (task 6–7 paralel).
- **Sim mode (jsdom, `webroot/index.html` + `bridge.js` via `resources:'usable'`)**: `window.AK` ada, `AK.real=false` (deteksi sim benar walau bridge.js dimuat); 0 error JS (window error + console.error + IntersectionObserver stub); 15/22 metrik `[data-t]` berubah dalam ~2 tick (cpu.u/f1, gpu.u/f, ram.g, z.t 2048 MB konsisten ZRAM 2 GB, tc/tg/tb, ma/pw/rate, sig, sto.g). Sisanya lambat/low-freq (cpu.u2, bat, volt, wifi, sto.u %) — bukan regresi. PASS.
- **Diff webroot vs prototipe `akasha-terminal (new claude).html`**: hanya 3 hunk JS (glue REAL: `AKapplyKeys`, `tickReal`, cabang `tick`, init REAL) + 1 baris `<script src="bridge.js"></script>` di head — sisanya verbatim. PASS.
- **`sh -n` (Git sh)**: 13 file OK — `module/*.sh` (5), `scripts/akashactl`, `scripts/tweaks/{battery,cpu,games,gpu,network,ramzram,thermal}.sh`. PASS.
- **akashactl smoke (`AKASHA_BASE=<tmp>` isolasi)**: `status`/`list`/`get`/`conflicts`/`revert` JSON valid; `list` = 32 tweak sesuai `registry.json` (mapping `handler` registry ↔ file `tweaks/<handler>.sh` 7/7 ada); `apply cpu.freq.a76 min 1200000` gagal rapi di host (sysfs absen → `ok:false` + log `apply FAIL`, state tetap `{}`) — perilaku skip sesuai plan §Risks. PASS.
- **Struktur CI (`.github/workflows/build.yml`)**: YAML parse OK (1 job, 8 step); semua path yang direferensikan ada (`webroot/`, `android/app/build.gradle`, `module/module.prop`, `module/META-INF`); guard task 4 kini lolos (module lengkap). Konsistensi android: namespace+applicationId `hyv.akasha.terminal`, minSdk 26, targetSdk 34, tanpa `uses-permission` (INTERNET tidak ada), `MainActivity` `addJavascriptInterface(RootBridge,"AkashaBridge")` ↔ `bridge.js` `window.AkashaBridge`, `loadUrl` ↔ path asset hasil copy CI. PASS.
- Catatan: validasi CI build penuh (APK + artifact) hanya di GitHub Actions (tanpa SDK lokal, sesuai plan); device test (flash KSU + grant root + apply clamp) belum. Jika task 8 (keselamatan boot) mengubah `service.sh`/`uninstall.sh` setelah snapshot ini, ulangi `sh -n` + smoke.

## 03.13 - 30/11/2026 — FIX: semua metrik "off" kecuali storage
Snapshot: `file03.13-30112026.html`

### Root cause
`cacheDOM()` menyimpan referensi via `$()` = `querySelector` → **single element**. Helper `setText/setBar/setTemp` memanggil `el.forEach(...)` → TypeError pada elemen tunggal → `tick()` throw di baris `setText(DOM.cpu_u,...)` pertama → seluruh update CPU/GPU/RAM/suhu/baterai berhenti. Storage (ditambahkan belakangan) memakai pola yang „kebetulan" sama namun tampak jalan karena teks awal.

### Fix
- Tambah `const arr=e=>!e?[]:(e.nodeType?[e]:[...e])`.
- `setText`, `setBar`, `setTemp` pakai `arr(el).forEach(...)` → terima elemen tunggal maupun NodeList/array.
- `setTemp` kini set `style.color` + textContent per elemen.
- `cacheDOM`: `DOM.cpu_core_t=$('[data-core]')` → `$$('[data-core]')` (8 core), karena dipakai `.forEach` di tick.
- Storage growth dinaikkan `rnd(-.02,.08)` GB/tick agar terlihat bergerak.

### Verifikasi (jsdom + IntersectionObserver stub)
tick 2 dtk: cpu.u 19→27, cpu.f1 1320→1450, gpu.u 12, ram.g 3.65→3.67, z.t update, tc/tg/tb naik, ma 4281→4332, volt 4,148, pw, rate, wifi, sig semua update. ERRORS: (none).


## 03.06 - 30/11/2026
Snapshot: `file03.06-30112026.html`
Target file: `Flow Monitor — Living Flow UI (5).html`

### Storage simulation (sebelumnya statis)
- Markup Penyimpanan:
  - Lama: `${gauge('sto','53%',53)}...<b>68 GB</b> terpakai<br>128 GB total`
  - Baru: `${gauge('sto','<span data-t="sto.u">53%</span>',53)}...<b><span data-t="sto.g">68</span> GB</b>`
- State: tambah `sto:68` ke objek `S`.
- `cacheDOM()`: tambah `DOM.sto_u`, `DOM.sto_b`, `DOM.sto_g`.
- `tick()`: `S.sto=clamp(S.sto+Math.max(0,rnd(-.004,.02)),40,118)` → percent `S.sto/128*100`, update teks & gauge.
- Rationale: semua metrik live; storage tadinya hardcode. Sekarang simulasi bounded slow-growth.

### Status metrik lain (sudah live, tidak diubah)
- CPU load + clock A76/A55 (2 core + 6 core), GPU load + clock, RAM + ZRAM + clock, suhu CPU/GPU/baterai, baterai % / arus (mA) / volt / daya / laju / sisa waktu, wifi dBm, uptime — semua disimulasikan via `tick()`.


## 02.58 - 30/11/2026
Snapshot: `file02.58-30112026.html`
Target file: `Flow Monitor — Living Flow UI (5).html`

### 1. Branding → Akasha Terminal
- `<title>Flow Monitor — Living Flow UI</title>` → `<title>Akasha Terminal</title>`
- `<span class="brand-dot"></span>Flow Monitor` → `<span class="brand-dot"></span>Akasha Terminal`
- `APP.name:'Flow Monitor'` → `'Akasha Terminal'`; `APP.pkg:'com.example.flowmonitor'` → `'com.example.akashaterminal'`
- Log export filename `flow-monitor-log-${stamp}.txt` → `akasha-terminal-log-${stamp}.txt`
- Rationale: unify project identity.

### 2. Lite Mode (Settings → Tampilan)
- Added toggle row: `<button class="switch" data-toggle="lite">`
- Added CSS block after `body.no-glow`:
  - `html[data-lite] .orb{display:none}` (orbs off)
  - `html[data-lite] .bg{background:var(--bg-a)}` (mesh gradients → solid bg)
  - backdrop-filter none on `.card/.topbar/.pill-nav/.dc/.sheet/.dd-menu/.dialog`
  - `html[data-lite]{--glass:var(--bg-a);--glass-2:var(--bg-a)}` solid surfaces
  - Light bg `#eaf2ff` (via `--bg-a` default), dark `#070d1c` (via `body.dark` override)
- Preserved transitions/animations (only bg/blur overridden).
- Rationale: performance option disable heavy visual effects.

### 3. Lite + Light color fixes
- `.pill-tab` color `--ink-2` / hover & active `--ink` (readable on bright pill)
- `.pill-tab.active svg` drop-shadow removed
- `.pill-action` color `--ink-2`, hover bg `--track`
- `.pill-indicator` → solid `var(--accent)`
- `.brand-dot` → solid `var(--accent)`
- `#infoBtn` shadow `0 2px 8px rgba(10,15,31,.15)` (light), `rgba(0,0,0,.5)` (dark)
- Rationale: default pill-nav uses white text for dark glass; on solid bright bg needs dark ink.

### 4. JS — setLite()
- `setLite(on)` toggles `data-lite` on `<html>`, syncs switch, persists `localStorage['ak_lite']`.
- Click handler on `[data-toggle="lite"]` + init restore on load.
- Rationale: persist user preference.

### Notes
- Adaptasi selector: file asli memakai `body.dark` (light = default `body`), bukan `.light`/`.dark` pada root seperti contoh di instruksi. Instruction selectors `[data-lite].light` → diterapkan sebagai `html[data-lite]` + `body.dark` override.
- `P.lite` state disimpan via `localStorage` langsung (bukan di objek `P` DEF) agar tidak masuk perhitungan tweak/profile.
