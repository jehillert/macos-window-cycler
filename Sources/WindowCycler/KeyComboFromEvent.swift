import AppKit
import Carbon.HIToolbox
import CycleCore

extension KeyCombo {
    /// Reads the combination pressed in a key-down event, or a Caps Lock press.
    init(event: NSEvent) {
        var modifiers: Modifiers = []
        if event.modifierFlags.contains(.control) { modifiers.insert(.control) }
        if event.modifierFlags.contains(.option) { modifiers.insert(.option) }
        if event.modifierFlags.contains(.shift) { modifiers.insert(.shift) }
        if event.modifierFlags.contains(.command) { modifiers.insert(.command) }

        let name = Self.specialKeyNames[Int(event.keyCode)] ?? Self.typedKeyName(event)
        self.init(keyCode: UInt32(event.keyCode), modifiers: modifiers, keyName: name)
    }

    private static func typedKeyName(_ event: NSEvent) -> String {
        let typed = event.characters(byApplyingModifiers: [])?.uppercased() ?? ""
        let name = typed.isEmpty ? "Key \(event.keyCode)" : typed
        return keypadCharacterKeys.contains(Int(event.keyCode)) ? "Keypad \(name)" : name
    }

    /// Keypad keys that type the same character as a key on the main keyboard.
    private static let keypadCharacterKeys: Set<Int> = [
        kVK_ANSI_Keypad0, kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3, kVK_ANSI_Keypad4,
        kVK_ANSI_Keypad5, kVK_ANSI_Keypad6, kVK_ANSI_Keypad7, kVK_ANSI_Keypad8, kVK_ANSI_Keypad9,
        kVK_ANSI_KeypadDecimal, kVK_ANSI_KeypadPlus, kVK_ANSI_KeypadMinus,
        kVK_ANSI_KeypadMultiply, kVK_ANSI_KeypadDivide, kVK_ANSI_KeypadEquals,
    ]

    /// Keys that type nothing readable.
    private static let specialKeyNames: [Int: String] = [
        kVK_CapsLock: "Caps Lock", kVK_ANSI_KeypadClear: "Num Lock", kVK_Help: "Help",
        kVK_Space: "Space", kVK_Tab: "⇥", kVK_Return: "↩", kVK_ANSI_KeypadEnter: "⌤",
        kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "⎋",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
        kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
        kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "Scroll Lock (F14)", kVK_F15: "F15",
        kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
    ]
}
