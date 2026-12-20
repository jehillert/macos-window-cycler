import AppKit
import Carbon.HIToolbox
import CycleCore
import Observation
import ServiceManagement

/// The user's choices, and the state shown in the Settings window.
@MainActor
@Observable
final class AppSettings {
    static let doublePressWaits: ClosedRange<Double> = 100...500

    private(set) var keyCombos: [HotKeyAction: KeyCombo] = [:]
    private(set) var displayTrigger = DisplayTrigger.off
    /// How long to wait for a second press, in milliseconds.
    var doublePressWait: Double = 200 {
        didSet { UserDefaults.standard.set(doublePressWait, forKey: StorageKey.doublePressWait) }
    }

    /// The action whose hotkey is being recorded.
    private(set) var recording: HotKeyAction?
    private(set) var hotKeyMessages: [HotKeyAction: String] = [:]
    private(set) var startsAtLogin = false
    private(set) var loginMessage: String?
    private(set) var hasAccessibilityAccess = false

    private enum StorageKey {
        static let displayTrigger = "displayTrigger"
        static let doublePressWait = "doublePressWait"

        static func keyCombo(_ action: HotKeyAction) -> String {
            switch action {
            case .nextWindow: "keyCombo"
            case .nextDisplay: "displayKeyCombo"
            }
        }
    }

    private let hotKeys: [HotKeyAction: HotKey]
    private var keyMonitor: Any?

    init(hotKeys: [HotKeyAction: HotKey]) {
        self.hotKeys = hotKeys
        load()
        refresh()
        useHotKeys()
    }

    private func load() {
        let defaults = UserDefaults.standard
        for action in HotKeyAction.allCases {
            keyCombos[action] = defaults.data(forKey: StorageKey.keyCombo(action)).flatMap {
                try? JSONDecoder().decode(KeyCombo.self, from: $0)
            }
        }
        displayTrigger = defaults.string(forKey: StorageKey.displayTrigger).flatMap(DisplayTrigger.init) ?? .off
        if let wait = defaults.object(forKey: StorageKey.doublePressWait) as? Double {
            doublePressWait = min(max(wait, Self.doublePressWaits.lowerBound), Self.doublePressWaits.upperBound)
        }
    }

    /// Rereads what the user can change in System Settings.
    func refresh() {
        hasAccessibilityAccess = AXIsProcessTrusted()
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }

    // MARK: Hotkeys

    func setDisplayTrigger(_ trigger: DisplayTrigger) {
        stopRecording()
        displayTrigger = trigger
        UserDefaults.standard.set(trigger.rawValue, forKey: StorageKey.displayTrigger)
        // The window hotkey may have changed to this one while it was unused.
        if keyCombos[.nextDisplay] == keyCombos[.nextWindow] {
            store(nil, for: .nextDisplay)
        }
        useHotKeys()
        if trigger == .hotKey, keyCombos[.nextDisplay] == nil {
            startRecording(.nextDisplay)
        }
    }

    /// Takes the next key press as the hotkey for `action`. Escape cancels.
    func startRecording(_ action: HotKeyAction) {
        stopRecording()
        hotKeys.values.forEach { $0.unregister() }
        KeyboardMapping.apply(for: [])
        hotKeyMessages[action] = nil
        recording = action
        // Caps Lock arrives only as a change of modifier flags.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            if event.type == .flagsChanged, event.keyCode != UInt16(kVK_CapsLock) { return event }
            MainActor.assumeIsolated { self?.record(event, for: action) }
            return nil
        }
    }

    func stopRecording() {
        guard recording != nil else { return }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        recording = nil
        useHotKeys()
    }

    func clearHotKey(_ action: HotKeyAction) {
        stopRecording()
        store(nil, for: action)
        useHotKeys()
    }

    private func record(_ event: NSEvent, for action: HotKeyAction) {
        let combo = KeyCombo(event: event)
        if combo.keyCode == UInt32(kVK_Escape), combo.modifiers.isEmpty {
            stopRecording()
            return
        }
        if combo.keyCode == KeyCombo.capsLockKeyCode { KeyboardMapping.switchOffCapsLock() }
        if actionsWithOwnHotKey.contains(where: { $0 != action && keyCombos[$0] == combo }) {
            hotKeyMessages[action] = action == .nextDisplay
                ? "\(combo.displayName) already switches windows. To use it for both, choose Double-press."
                : "\(combo.displayName) already switches displays. Choose another hotkey."
            return
        }
        store(combo, for: action)
        stopRecording()
    }

    private func store(_ combo: KeyCombo?, for action: HotKeyAction) {
        keyCombos[action] = combo
        UserDefaults.standard.set(combo.flatMap { try? JSONEncoder().encode($0) }, forKey: StorageKey.keyCombo(action))
    }

    private var actionsWithOwnHotKey: [HotKeyAction] {
        displayTrigger == .hotKey ? [.nextWindow, .nextDisplay] : [.nextWindow]
    }

    /// Starts listening for the chosen hotkeys and stops listening for any others.
    private func useHotKeys() {
        hotKeyMessages = [:]
        hotKeys.values.forEach { $0.unregister() }
        let wanted = actionsWithOwnHotKey.compactMap { action in keyCombos[action].map { (action, $0) } }
        let isMapped = KeyboardMapping.apply(for: wanted.map(\.1))
        for (action, combo) in wanted where !isMapped || hotKeys[action]?.register(combo) != true {
            hotKeyMessages[action] = "\(combo.displayName) isn't available. Choose another hotkey."
        }
    }

    // MARK: Login

    func setStartsAtLogin(_ enabled: Bool) {
        loginMessage = nil
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginMessage = error.localizedDescription
        }
        if SMAppService.mainApp.status == .requiresApproval {
            loginMessage = "Allow macos-window-cycler under Login Items in System Settings."
            SMAppService.openSystemSettingsLoginItems()
        }
        refresh()
    }

    // MARK: Accessibility

    func openAccessibilitySettings() {
        // Asking adds the app to the Accessibility list, so the user only has to switch it on.
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }
}
