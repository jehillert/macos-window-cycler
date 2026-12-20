# Window Cycler

A macOS menu bar app. Press your hotkey to bring the next window on the active
display to the front. Windows on other displays are not part of the cycle.
A second hotkey, or a double press of the first, moves to the next display.

## Build and run

    ./build.sh
    open "build/Window Cycler.app"

On first launch, choose a hotkey and turn on Accessibility access in Settings.
Move the app to `/Applications` before turning on "Start at login", so that a
rebuild or cleanup does not remove the copy macOS starts.

Run `./make-icon.sh` after changing the icon drawing in `StatusIcon.swift`.

## Layout

- `Sources/CycleCore`: cycle order, display choice, and hotkey rules. No UI, unit tested.
- `Sources/WindowCycler`: window control, hotkey, menu bar icon, and settings.
- `Tools/AppIcon`: draws the app icon from the menu bar icon.
- `docs/superpowers`: design and plan.
