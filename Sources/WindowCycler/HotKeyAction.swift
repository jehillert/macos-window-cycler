/// What a hotkey does.
enum HotKeyAction: UInt32, CaseIterable {
    /// Bring the next window on the active display to the front.
    case nextWindow = 1
    /// Move to the front window of the next display.
    case nextDisplay = 2
}

/// How the user chose to trigger `HotKeyAction.nextDisplay`.
enum DisplayTrigger: String {
    case off
    case doublePress
    case hotKey
}
