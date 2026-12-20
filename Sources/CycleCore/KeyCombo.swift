/// A hotkey: one key plus its modifiers.
public struct KeyCombo: Codable, Equatable, Sendable {
    public struct Modifiers: OptionSet, Codable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }

        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let shift = Modifiers(rawValue: 4)
        public static let command = Modifiers(rawValue: 8)
    }

    public let keyCode: UInt32
    public let modifiers: Modifiers
    /// The key's name as shown to the user, such as "K" or "F5".
    public let keyName: String

    public init(keyCode: UInt32, modifiers: Modifiers, keyName: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.keyName = keyName
    }

    /// Whether this hotkey takes over a key people use in other apps, such as a
    /// letter or an arrow. Function keys, Num Lock, and Scroll Lock are rarely missed.
    public var replacesEverydayKey: Bool {
        let isFunctionKey = keyName.count > 1 && keyName.first == "F" && Int(keyName.dropFirst()) != nil
        let isRarelyMissed = [Self.numLockKeyCode, Self.scrollLockKeyCode].contains(keyCode)
        return modifiers.isDisjoint(with: [.control, .option, .command]) && !isFunctionKey && !isRarelyMissed
    }

    /// Num Lock on PC keyboards, Clear on Apple keypads.
    public static let numLockKeyCode: UInt32 = 71
    public static let capsLockKeyCode: UInt32 = 57
    /// Scroll Lock on PC keyboards, F14 on Apple keyboards.
    public static let scrollLockKeyCode: UInt32 = 107

    /// The combination in the standard macOS symbol order, such as "⌃⌥K".
    public var displayName: String {
        let symbols: [(Modifiers, String)] = [
            (.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘"),
        ]
        return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + keyName
    }
}
