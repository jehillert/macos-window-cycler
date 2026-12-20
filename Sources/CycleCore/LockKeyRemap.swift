/// One key turned into another before apps see it. Keys are USB HID usages.
public struct KeyMapping: Equatable, Sendable {
    public let from: UInt64
    public let to: UInt64

    public init(from: UInt64, to: UInt64) {
        self.from = from
        self.to = to
    }
}

/// Makes lock keys work as hotkeys by turning them into the keypad comma while in use.
///
/// Caps Lock never reaches apps as a key press, and Num Lock sometimes arrives
/// as several. The keypad comma behaves like an ordinary key, is found mainly on
/// Japanese and Brazilian keyboards, and is rarely used for remapping, unlike F13 to F20.
public enum LockKeyRemap {
    private static let standInKeyCode: UInt32 = 95
    private static let standInUsage: UInt64 = 0x7_0000_0085

    /// The HID usages behind each lock key's key code. macOS gives Scroll Lock
    /// and F14 the same key code, so both are listed.
    private static let lockKeyUsages: [UInt32: [UInt64]] = [
        KeyCombo.capsLockKeyCode: [0x7_0000_0039],
        KeyCombo.numLockKeyCode: [0x7_0000_0053],
        KeyCombo.scrollLockKeyCode: [0x7_0000_0047, 0x7_0000_0069],
    ]

    /// The key code that arrives when the user presses `combo`.
    public static func keyCodeToListenFor(_ combo: KeyCombo) -> UInt32 {
        lockKeyUsages[combo.keyCode] == nil ? combo.keyCode : standInKeyCode
    }

    /// The mappings macOS should use for `combo`, or for no hotkey.
    /// Keeps the user's own mappings and drops any this app left behind.
    public static func mappings(for combo: KeyCombo?, keeping current: [KeyMapping]) -> [KeyMapping] {
        let lockUsages = lockKeyUsages.values.joined()
        let others = current.filter { !($0.to == standInUsage && lockUsages.contains($0.from)) }
        let needed = combo.flatMap { lockKeyUsages[$0.keyCode] } ?? []
        return others + needed.map { KeyMapping(from: $0, to: standInUsage) }
    }
}
