import Carbon.HIToolbox
import CycleCore
import Foundation

/// Listens for one system-wide hotkey.
@MainActor
final class HotKey {
    private let onPress: @MainActor () -> Void
    private var registration: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var lastPress: TimeInterval?

    init(onPress: @escaping @MainActor () -> Void) {
        self.onPress = onPress
        installHandler()
    }

    /// Replaces the current hotkey. Returns `false` if macOS refuses the new one.
    /// A lock key also needs `KeyboardMapping.apply(for:)`.
    func register(_ combo: KeyCombo) -> Bool {
        unregister()
        let identifier = EventHotKeyID(signature: 0x5743_5943 /* "WCYC" */, id: 1)
        let status = RegisterEventHotKey(
            LockKeyRemap.keyCodeToListenFor(combo), combo.modifiers.carbonFlags, identifier, GetApplicationEventTarget(), 0, &registration
        )
        return status == noErr
    }

    func unregister() {
        if let registration { UnregisterEventHotKey(registration) }
        registration = nil
    }

    private func pressed(at time: TimeInterval) {
        let gap = lastPress.map { "\(Int((time - $0) * 1000)) ms after the last one" } ?? "first one"
        PressLog.note("press, \(gap)")
        lastPress = time
        onPress()
    }

    /// The app keeps its single `HotKey` until it quits, so the unretained
    /// pointer handed to Carbon stays valid.
    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                guard let context else { return OSStatus(eventNotHandledErr) }
                let hotKey = Unmanaged<HotKey>.fromOpaque(context).takeUnretainedValue()
                let time = GetEventTime(event)
                MainActor.assumeIsolated { hotKey.pressed(at: time) }
                return noErr
            },
            1, &eventType, Unmanaged.passUnretained(self).toOpaque(), &handler
        )
    }
}

private extension KeyCombo.Modifiers {
    var carbonFlags: UInt32 {
        var flags = 0
        if contains(.control) { flags |= controlKey }
        if contains(.option) { flags |= optionKey }
        if contains(.shift) { flags |= shiftKey }
        if contains(.command) { flags |= cmdKey }
        return UInt32(flags)
    }
}
