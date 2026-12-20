# macos-window-cycler Implementation Plan

**Goal:** A menu bar app whose hotkey cycles the windows on the active display.
**Spec:** `docs/superpowers/specs/2026-12-19-window-cycler-design.md`
**Tech stack:** Swift 6, AppKit, SwiftUI, Accessibility, Carbon hotkeys, ServiceManagement. macOS 14+.

## Tasks

1. **`CycleCore`** (pure logic, unit tested)
   - `CycleRing<ID>.next(stack:trustRing:) -> ID?` remembers the cycle order.
   - `bestDisplay(for:among:) -> Int?` picks the display showing most of a window.
   - `KeyCombo` describes, validates, and displays a hotkey.
2. **Window control:** `WindowStack` lists a display's windows front to back,
   `WindowSwitcher` raises the next one.
3. **Interface:** `StatusIcon`, `HotKey`, `HotKeyRecorder`, `SettingsView`, `AppDelegate`.
4. **Packaging:** `build.sh` tests, builds, bundles, and signs the app.

## Review focus

- Pressing the hotkey faster than macOS reports the new order: keep advancing.
- Two windows of one app with identical frames: both are visited.
- A window that refuses to be raised: skip it.
- An unresponsive app: a short timeout, not a hang.
- Accessibility access missing: show Settings instead of failing silently.
