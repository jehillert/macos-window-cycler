import Carbon.HIToolbox
import CycleCore
import Foundation

/// Listens for the system-wide hotkey of one action.
@MainActor
final class HotKey {
    private let action: HotKeyAction
    private let onPress: @MainActor () -> Void
    private var registration: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private var lastPress: TimeInterval?

    init(action: HotKeyAction, onPress: @escaping @MainActor () -> Void) {
        self.action = action
        self.onPress = onPress
        installHandler()
    }

    /// Replaces the current hotkey. Returns `false` if macOS refuses the new one.
    /// A lock key also needs `KeyboardMapping.apply(for:)`.
    func register(_ combo: KeyCombo) -> Bool {
        unregister()
        let identifier = EventHotKeyID(signature: 0x5743_5943 /* "WCYC" */, id: action.rawValue)
        let status = RegisterEventHotKey(
            LockKeyRemap.keyCodeToListenFor(combo), combo.modifiers.carbonFlags, identifier,
            GetApplicationEventTarget(), 0, &registration
        )
        return status == noErr
    }

    func unregister() {
        if let registration { UnregisterEventHotKey(registration) }
        registration = nil
    }

    private func pressed(at time: TimeInterval) {
        let gap = lastPress.map { "\(Int((time - $0) * 1000)) ms after the last one" } ?? "first one"
        PressLog.note("\(action) press, \(gap)")
        lastPress = time
        onPress()
    }

    /// The app keeps each `HotKey` until it quits, so the unretained pointer
    /// handed to Carbon stays valid.
    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                guard let context else { return OSStatus(eventNotHandledErr) }
                let hotKey = Unmanaged<HotKey>.fromOpaque(context).takeUnretainedValue()
                var identifier = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &identifier
                )
                let pressedID = identifier.id
                let time = GetEventTime(event)
                return MainActor.assumeIsolated {
                    // Every `HotKey` hears every press, so pass on the ones for another action.
                    guard pressedID == hotKey.action.rawValue else { return OSStatus(eventNotHandledErr) }
                    hotKey.pressed(at: time)
                    return noErr
                }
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
