/// One key turned into another before apps see it. Keys are USB HID usages.
public struct KeyMapping: Equatable, Sendable {
    public let from: UInt64
    public let to: UInt64

    public init(from: UInt64, to: UInt64) {
        self.from = from
        self.to = to
    }
}

/// Makes lock keys work as hotkeys by turning each into a stand-in key while in use.
///
/// Caps Lock never reaches apps as a key press, and Num Lock sometimes arrives
/// as several. The stand-ins behave like ordinary keys, are found mainly on
/// Japanese and Brazilian keyboards, and are rarely used for remapping, unlike
/// F13 to F20.
public enum LockKeyRemap {
    private struct StandIn {
        /// The HID usages of the lock key.
        let replaces: [UInt64]
        let usage: UInt64
        let keyCode: UInt32
    }

    private static let standIns: [UInt32: StandIn] = [
        // The keypad comma.
        KeyCombo.numLockKeyCode: StandIn(replaces: [0x7_0000_0053], usage: 0x7_0000_0085, keyCode: 95),
        // The Japanese underscore key.
        KeyCombo.capsLockKeyCode: StandIn(replaces: [0x7_0000_0039], usage: 0x7_0000_0087, keyCode: 94),
        // The yen key. macOS gives Scroll Lock and F14 the same key code, so it replaces both.
        KeyCombo.scrollLockKeyCode: StandIn(
            replaces: [0x7_0000_0047, 0x7_0000_0069], usage: 0x7_0000_0089, keyCode: 93
        ),
    ]

    /// The key code that arrives when the user presses `combo`.
    public static func keyCodeToListenFor(_ combo: KeyCombo) -> UInt32 {
        standIns[combo.keyCode]?.keyCode ?? combo.keyCode
    }

    /// The mappings macOS should use while `combos` are the hotkeys.
    /// Keeps the user's own mappings and drops any this app left behind.
    public static func mappings(for combos: [KeyCombo], keeping current: [KeyMapping]) -> [KeyMapping] {
        let own = standIns.values.flatMap(mappings(of:))
        var result = current.filter { !own.contains($0) }
        for mapping in combos.compactMap({ standIns[$0.keyCode] }).flatMap(mappings(of:)) where !result.contains(mapping) {
            result.append(mapping)
        }
        return result
    }

    private static func mappings(of standIn: StandIn) -> [KeyMapping] {
        standIn.replaces.map { KeyMapping(from: $0, to: standIn.usage) }
    }
}
