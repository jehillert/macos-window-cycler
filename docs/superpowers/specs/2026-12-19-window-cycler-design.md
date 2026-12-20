# Window Cycler: design

Status: approved 2026-12-19

## Intent

Flip through overlapping windows on one display with a single hotkey, without
affecting the other display. With windows A, B, C (front to back), repeated
presses activate B, C, A, and so on.

## Behavior

- **Active display:** the one holding the focused window, not the mouse.
- **What it cycles:** normal windows on that display in the current Space,
  including several from one app. Minimized and hidden windows are skipped.
- **Spanning windows** belong to the display showing most of their area.
- **Restarting the cycle:** focusing another window, or opening or closing one,
  restarts the cycle from the real on-screen order.
- **Nothing to cycle:** with fewer than two windows the hotkey does nothing.

## Interface

- Menu bar only, no Dock icon. The icon is a monochrome template image of
  stacked windows, so macOS tints it like the other menu bar icons.
- Menu: "Settings…" and "Quit Window Cycler".
- The hotkey can be a combination or any single key, such as Num Lock. Settings
  warns when a single key is one people use in other apps. Escape cancels.
- **Lock keys** (Caps Lock, Num Lock, Scroll Lock) are turned into the keypad comma
  while one is the hotkey, because macOS doesn't deliver them as reliable key
  presses. Few keyboards have that key, and people rarely remap to it.
  Settings still shows the key the user chose. Quitting or choosing another
  hotkey restores the key, and the user's own key mappings are kept.
- Settings window: hotkey recorder, "Start at login" switch, and Accessibility
  permission status. The hotkey and login choice survive restarts.

## Constraints

- macOS requires the user to grant Accessibility access.
- No supported API sends another app's window to the back.
- Native Swift, no third-party dependencies, signed so that the permission
  survives rebuilds.

## Approaches

1. **Remember the order and raise the next window (chosen).** No flicker and
   only supported features. Edges of windows behind the front one may not match
   a true stack.
2. **Re-raise every window on each press.** Exact order, but flickers.
3. **Private window server calls.** Exact order, but weakens system security.

## Non-goals

Window previews, moving or resizing windows, cycling across displays or Spaces.
