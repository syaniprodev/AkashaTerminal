# AGENTS.md — Akasha Terminal (Living Flow UI)

## Objective
Tool for monitoring and tweaking mobile device components (CPU, GPU, RAM, battery, network)—similar to DevCheck—supporting both root and non-root tweaks, featuring a "ColorOS 17 Living Flow" design language.
Final goal: An APK file. Current phase: MODUL ROOT + APK (AZenith model).

## Current Phase (MANDATORY) — Modul Root + APK (AZenith model)
- Deliverables per phase: **KernelSU module** (Magisk-format zip: `META-INF`, `customize.sh`, `post-fs-data.sh`, `service.sh`, `action.sh`, `uninstall.sh`, `module.prop` — shell scripts ONLY, no native binaries) + **standalone APK** (`hyv.akasha.terminal`, WebView + libsu RootBridge) + GitHub Actions CI (no local SDK).
- UI source of truth: `webroot/index.html` (verbatim from prototype `akasha-terminal (new claude).html`).
- Dual data mode: `webroot/bridge.js` detects `window.AkashaBridge` → real mode; absent → simulation mode (prototype behavior, unchanged). UI stays agnostic to the data source.
- All root operations go through **`akashactl`** (single CLI entry point, JSON single-line stdout). The app NEVER writes sysfs directly.
- State persist: `/data/adb/akasha/config/state.json`; log: `/data/adb/akasha/log.txt`.
- Prohibited: complex state management, API services, backends. Allowed: libsu shell bridge + a single simple state object for the simulation.
- Tweak porting policy: reimplement popular tweaks (never copy files from other modules); other modules are behavior references only. Feature conflicts between sources are NOT decided unilaterally — list them and ask the user one by one.
- Boot safety: restore state each boot (`service.sh`); boot counter ≥ 3 failed boots → auto-revert all risky tweaks; `uninstall.sh` reverts everything; conflict scan vs `config/conflicts.json`.
- Demo device: Infinix Hot 50, Helio G100 (2× A76 + 6× A55), Mali-G57, 6 GB RAM, 2 GB ZRAM, UFS storage, Android 16, rooted.

## Real-time Simulation (fallback mode)
Active only when `window.AkashaBridge` is absent (browser demo / non-root device). In real mode these rules still govern consistency expectations for the data source.
- A single simulation module with a `tick()` loop (interval configurable to 0.5, 1, or 2 seconds via Settings). UI components only read these values; they are agnostic to the data source. This module will later be replaced by real data without requiring changes to the UI.
- Values ​​follow a "bounded random walk" (with occasional spikes) rather than pure, unconstrained randomness. Example: CPU load per core ranges from 2–100%, with a 5% probability of a spike.
- Derived values ​​must be logically consistent: clock speeds should reflect load, the governor, and any applied tweaks; temperature should correlate with load; ZRAM should align with its configured size and algorithm; and battery metrics should account for charging status, current flow, bypass mode, and auto-cut-off.
- Applied tweaks must directly influence the simulation (e.g., disabling a core sets its status to "Off"; setting a CPU/GPU percentage limit reduces the clock speed).
- Live graphs: maintain a history of 48 data points per series; the temperature graph uses a dedicated red-colored scale.
- Efficiency: update only the elements on the active page (plus the RAM card, if expanded); re-render text only when values ​​change; pause updates when the tab is hidden; and perform a single refresh upon navigating to a new page.
- "Reduced motion" mode: numerical values ​​continue to update, but animations are disabled.

## Page
Bottom menu (options): Home, Monitor, Performance, Network, Battery, Settings.
Subpages: Speed ​​test (under Network), Per-game tweaks (under Performance). Subpages utilize their parent tab and are accessed via `data-go`.

## Design
- Soft glassmorphism, subtle mesh gradients, clean typography.
- Theming via CSS variables (`--accent`, `--accent-2`, `--g1`, `--g2`, `--glow`, `--ink*`, `--glass*`). Both dark and light modes are mandatory. Primary and secondary colors must be user-customizable.
- Font colors: dark mode `#F2F5FF` / `rgba(220,227,245,.70)`; light mode `#0A0F1F` / alpha .70.
- Motion: `cubic-bezier(.34,1.45,.5,1)` spring-like easing; restricted to `transform` and `opacity` properties; must respect `prefers-reduced-motion`.
- UI text: Indonesian. Code identifiers: English.

## Standard UI Patterns (reuse existing, do not create new ones)
Components: `.card`, `.dc` (dashboard card), `.btn` (primary/ghost/danger), `.chip`, `.switch`, `.seg`, `.slider`, `.badge`, `.bar`, bottom sheets, centered dialogs, popover dropdowns (`#ddMenu`), and navigation pills.
- Action buttons: feature ripple, spotlight, and spring-press effects. Buttons that trigger page navigation (`data-go`) and bottom menu items: NO ripple effect.
- On/off = toggle (not a checkbox). Single selection = radio button. Dropdowns = glass-style popovers.
- Risky tweaks (clock, ZRAM, thermal, charging, core): changes trigger an "Apply" bar above the bottom menu, which remains visible until "Apply" or "Back" is selected. Change details must be written to the log. Safe tweaks take effect immediately.
- Clearing history/logs: requires a centered confirmation dialog.
- Root status badge (green for root, yellow for non-root) located in the top bar, to the left of the bell icon. If root is unavailable, risky tweaks are blocked.
- Updates: only update visible elements (on the active page). Do not update hidden elements. - Log export: .txt file; sequence: mobile device data, date, log.

## YAGNI
- Focus solely on layout, visual components, and lightweight transitions/animations.
- Reuse existing components, Layout, visual components, animations transitions. Do not introduce unnecessary abstractions, libraries, or unrequested features.
- A live simulation is not overengineering; it is the essence of the prototype fallback. Avoid building out the surrounding architecture (stores, services, backends).

## Token efficiency and hallucination prevention
- Read only the files/components explicitly referenced via `@file`.
- Edit only the relevant markup/CSS/JS (use targeted find-and-replace). Do not rewrite sections that remain unchanged.
- If information is missing from the provided files or instructions, ask—do not invent details.
- Targeted find-and-replace edits only

## Change tracking
- For every code modification or deletion, record it in the `CHANGELOG` (include the original code, the updated code, and the rationale).

## Open decisions (consult the user; do not make unilateral decisions)
- Developer details (name, email, links) and device specifications (other than the Helio G100).
- Keystore release + online update channel (later, at publish time; module.prop developer fields use placeholder `hyv`).
- Reference module/APK paths for the feature merge are provided by the user when needed (never guessed).