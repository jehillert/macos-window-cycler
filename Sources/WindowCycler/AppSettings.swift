import AppKit
import Carbon.HIToolbox
import CycleCore
import Observation
import ServiceManagement

/// The user's choices, and the state shown in the Settings window.
@MainActor
@Observable
final class AppSettings {
    private(set) var keyCombo: KeyCombo?
    private(set) var isRecording = false
    private(set) var hotKeyMessage: String?
    private(set) var startsAtLogin = false
    private(set) var loginMessage: String?
    private(set) var hasAccessibilityAccess = false

    private static let keyComboKey = "keyCombo"
    private let hotKey: HotKey
    private var keyMonitor: Any?

    init(hotKey: HotKey) {
        self.hotKey = hotKey
        refresh()
        if let data = UserDefaults.standard.data(forKey: Self.keyComboKey),
           let saved = try? JSONDecoder().decode(KeyCombo.self, from: data) {
            keyCombo = saved
        }
        useCurrentHotKey()
    }

    /// Rereads what the user can change in System Settings.
    func refresh() {
        hasAccessibilityAccess = AXIsProcessTrusted()
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }

    // MARK: Hotkey

    /// Takes the next key press as the new hotkey. Escape cancels.
    func startRecording() {
        guard !isRecording else { return }
        hotKey.unregister()
        KeyboardMapping.apply(for: nil)
        hotKeyMessage = nil
        isRecording = true
        // Caps Lock arrives only as a change of modifier flags.
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            if event.type == .flagsChanged, event.keyCode != UInt16(kVK_CapsLock) { return event }
            MainActor.assumeIsolated { self?.record(event) }
            return nil
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        isRecording = false
        useCurrentHotKey()
    }

    func clearHotKey() {
        stopRecording()
        keyCombo = nil
        useCurrentHotKey()
        UserDefaults.standard.removeObject(forKey: Self.keyComboKey)
    }

    private func record(_ event: NSEvent) {
        let combo = KeyCombo(event: event)
        if combo.keyCode == UInt32(kVK_Escape), combo.modifiers.isEmpty {
            stopRecording()
            return
        }
        if combo.keyCode == KeyCombo.capsLockKeyCode { KeyboardMapping.switchOffCapsLock() }
        keyCombo = combo
        UserDefaults.standard.set(try? JSONEncoder().encode(combo), forKey: Self.keyComboKey)
        stopRecording()
    }

    /// Starts listening for the chosen hotkey, or stops if there is none.
    func useCurrentHotKey() {
        hotKeyMessage = nil
        let isMapped = KeyboardMapping.apply(for: keyCombo)
        guard let keyCombo else {
            hotKey.unregister()
            return
        }
        if !isMapped || !hotKey.register(keyCombo) {
            hotKeyMessage = "\(keyCombo.displayName) isn't available. Choose another hotkey."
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
            loginMessage = "Allow Window Cycler under Login Items in System Settings."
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
