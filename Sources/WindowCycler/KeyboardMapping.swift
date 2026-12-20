import CycleCore
import Foundation
import IOKit.hidsystem

/// Reads and changes the keyboard settings macOS applies before apps see a key.
/// macOS forgets these mappings at restart, so the app sets them at each launch.
@MainActor
enum KeyboardMapping {
    private static let property = "UserKeyMapping" as CFString
    private static let client = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)

    /// Turns lock keys among the hotkeys into their stand-ins, and others back.
    /// Returns `false` if macOS refuses.
    @discardableResult
    static func apply(for combos: [KeyCombo]) -> Bool {
        let current = read()
        let wanted = LockKeyRemap.mappings(for: combos, keeping: current)
        guard wanted != current else { return true }
        let entries = wanted.map {
            [kIOHIDKeyboardModifierMappingSrcKey: $0.from, kIOHIDKeyboardModifierMappingDstKey: $0.to]
        }
        return IOHIDEventSystemClientSetProperty(client, property, entries as CFArray)
    }

    /// Undoes the Caps Lock that pressing the key to record it switched on.
    static func switchOffCapsLock() {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        guard service != 0 else { return }
        defer { IOObjectRelease(service) }
        var connection: io_connect_t = 0
        guard IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connection) == KERN_SUCCESS
        else { return }
        defer { IOServiceClose(connection) }
        IOHIDSetModifierLockState(connection, Int32(kIOHIDCapsLockState), false)
    }

    private static func read() -> [KeyMapping] {
        let entries = IOHIDEventSystemClientCopyProperty(client, property) as? [[String: NSNumber]] ?? []
        return entries.compactMap { entry in
            guard let from = entry[kIOHIDKeyboardModifierMappingSrcKey],
                  let to = entry[kIOHIDKeyboardModifierMappingDstKey]
            else { return nil }
            return KeyMapping(from: from.uint64Value, to: to.uint64Value)
        }
    }
}
