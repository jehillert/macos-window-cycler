# macos-window-cycler

macos-window-cycler is a small macOS menu bar app for getting around overlapping
windows from the keyboard. It has two actions:

- **Switch window** brings the next window on the display you're working in to
  the front. Keep pressing to go through all of them. Windows on your other
  displays stay where they are.
- **Switch display** moves you to the front window on your next display.

![Two displays with overlapping windows. Hotkey 1 cycles the windows on the active display. Hotkey 2, or a double press of hotkey 1, moves to the other display.](docs/images/demo.gif)

> [!WARNING]
> This app was created via 2-hour vibe coding session with Claude. The code
> has not been rigorously human reviewed. Use it at your own risk.

## Compatibility

macos-window-cycler has only been tested on **macOS 26.7.5 Beta**.

It should also work on these versions, but **none of them have been tested**:

- macOS 14 Sonoma
- macOS 15 Sequoia
- Other releases of macOS 26 Tahoe
- macOS 27

It won't run on macOS 13 or earlier.

## Install

You need macOS 14 or later and Xcode 16 or later.

1. Clone the repository and build the app:

   ```bash
   git clone https://github.com/jehillert/macos-window-cycler.git
   cd macos-window-cycler
   ./build.sh
   ```

2. Copy the app to your Applications folder and open it:

   ```bash
   cp -R "build/macos-window-cycler.app" /Applications/
   open "/Applications/macos-window-cycler.app"
   ```

3. In the Settings window that opens, click **Turn On…** next to
   **Accessibility access**, then switch on macos-window-cycler in System Settings.
   macOS requires this before an app can switch other apps' windows.

To update, quit macos-window-cycler, pull the latest code, and repeat steps 1 and 2
without cloning. If you don't have an Apple signing certificate, macOS may ask
for Accessibility access again after each build.

## Use

macos-window-cycler has no Dock icon. Look for the stacked windows in the menu bar,
shown here on the left:

<img src="docs/images/menu-bar.png" alt="The macos-window-cycler icon, three stacked windows, at the left of a row of menu bar icons" width="250">

Click the icon and choose **Settings…**

<img src="docs/images/settings.png" alt="The Settings window, with Num Lock set to switch windows and a double press set to switch displays" width="420">

### Switch window

Click the button and press the key or combination you want. Press Escape to
cancel.

Any single key works, including Caps Lock, Num Lock, and Scroll Lock. The key
stops doing its usual job while it is your hotkey, and gets it back when you
choose another one or quit the app.

### Switch display

This is off until you choose how to trigger it:

- **Double-press** uses two quick presses of your first hotkey. A single press
  then waits briefly, in case a second one is coming, before it switches
  windows. If your double presses aren't recognized, make the wait longer. If
  single presses feel slow, make it shorter.
- **Separate hotkey** uses a key or combination of its own. Neither action
  waits.

With three or more displays, each press moves to the next one from left to
right, then starts again. Displays with no open windows are skipped.

### Start at login

Turn this on to open macos-window-cycler whenever you log in or restart.

Move the app to your Applications folder first. macOS opens the copy that was
running when you turned this on, and the one in the `build` folder is replaced
every time you build. If you already turned it on from there, quit Window
Cycler, move it from `build` to Applications, and open it from there.

## Good to know

- Minimized windows, hidden apps, and windows on other desktops (Spaces) are
  skipped.
- If a lock key doesn't go back to normal after the app crashes, open and quit
  macos-window-cycler, or restart your Mac.
- macos-window-cycler writes a short entry to the macOS log each time it switches. It
  contains app names and timings, never window titles, and stays on your Mac.

## Development

| Command | What it does |
|---|---|
| `swift test` | Runs the tests. |
| `./build.sh` | Tests, builds, and signs `build/macos-window-cycler.app`. |
| `./make-icon.sh` | Redraws the app icon after a change to `StatusIcon.swift`. |
| `./make-demo.sh` | Redraws the animation above. |

- `Sources/CycleCore`: cycle order, display choice, and hotkey rules. No UI, unit tested.
- `Sources/WindowCycler`: window control, hotkeys, menu bar icon, and settings.
- `Tools`: draws the app icon and the animation.
- `docs/superpowers`: design and plan.

## Contributing

This repository is not actively maintained, but pull requests are welcome.

## License

macos-window-cycler is free for anyone to use, change, and share under the
[MIT License](LICENSE).
