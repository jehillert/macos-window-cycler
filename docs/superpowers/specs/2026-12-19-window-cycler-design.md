# macos-window-cycler: design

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
- **Switching displays** (off by default): activates the front normal window of
  the next display, left to right and then around. Displays without windows are
  skipped. The mouse pointer stays put.
- **Double press:** the user can trigger this with two quick presses of the
  window hotkey instead of a separate one. Only then does a single press wait
  for a possible second one: 200 ms by default, adjustable from 100 to 500 ms.

## Interface

- Menu bar only, no Dock icon. The icon is a monochrome template image of
  stacked windows, so macOS tints it like the other menu bar icons.
- Menu: "Settings…" and "Quit macos-window-cycler".
- The hotkey can be a combination or any single key, such as Num Lock. Settings
  warns when a single key is one people use in other apps. Escape cancels.
- **Lock keys** (Caps Lock, Num Lock, Scroll Lock) are each turned into a key of
  their own that few keyboards have (the keypad comma, the Japanese underscore,
  and the yen key) while they are a hotkey, because macOS doesn't deliver them
  as reliable key presses.
  Settings still shows the key the user chose. Quitting or choosing another
  hotkey restores the key, and the user's own key mappings are kept.
- Settings window: a hotkey for each action, how to trigger switching displays,
  the double-press wait, "Start at login" switch, and Accessibility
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

Window previews, moving or resizing windows, mixing windows of several displays or Spaces in one cycle.
