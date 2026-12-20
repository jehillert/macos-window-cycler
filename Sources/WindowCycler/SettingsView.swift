import SwiftUI

struct SettingsView: View {
    let settings: AppSettings

    var body: some View {
        Form {
            Section {
                LabeledContent("Switch window") { HotKeyField(settings: settings, action: .nextWindow) }
            } footer: {
                footer(explanation(
                    for: .nextWindow, default: "Brings the next window on the active display to the front."
                ))
            }
            Section {
                displayTriggerPicker
                switch settings.displayTrigger {
                case .off: EmptyView()
                case .doublePress: doublePressWaitSlider
                case .hotKey: LabeledContent("Hotkey") { HotKeyField(settings: settings, action: .nextDisplay) }
                }
            } footer: {
                footer(displayExplanation)
            }
            Section {
                Toggle("Start at login", isOn: Binding(
                    get: { settings.startsAtLogin },
                    set: { settings.setStartsAtLogin($0) }
                ))
            } footer: {
                if let message = settings.loginMessage { footer(message) }
            }
            Section {
                LabeledContent("Accessibility access") { accessibilityStatus }
            } footer: {
                if !settings.hasAccessibilityAccess {
                    footer("macOS requires this before macos-window-cycler can switch windows.")
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .task {
            // macOS sends no notification when the user changes these in System Settings.
            while !Task.isCancelled {
                settings.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private var displayTriggerPicker: some View {
        Picker("Switch display", selection: Binding(
            get: { settings.displayTrigger },
            set: { settings.setDisplayTrigger($0) }
        )) {
            Text("Off").tag(DisplayTrigger.off)
            Text("Double-press \(settings.keyCombos[.nextWindow]?.displayName ?? "the hotkey")")
                .tag(DisplayTrigger.doublePress)
            Text("Separate hotkey").tag(DisplayTrigger.hotKey)
        }
    }

    private var doublePressWaitSlider: some View {
        LabeledContent("Wait for second press") {
            HStack {
                Slider(
                    value: Binding(get: { settings.doublePressWait }, set: { settings.doublePressWait = $0 }),
                    in: AppSettings.doublePressWaits, step: 25
                ) { Text("Wait for second press") }
                    .labelsHidden()
                    .frame(width: 130)
                Text("\(Int(settings.doublePressWait)) ms")
                    .monospacedDigit()
                    .frame(width: 52, alignment: .trailing)
            }
        }
    }

    private var displayExplanation: String {
        let purpose = "Moves to the front window on the next display."
        switch settings.displayTrigger {
        case .off:
            return purpose
        case .doublePress where settings.keyCombos[.nextWindow] == nil:
            return "Set a hotkey for switching windows first."
        case .doublePress:
            return purpose + " A single press waits this long before switching windows."
        case .hotKey:
            return explanation(for: .nextDisplay, default: purpose)
        }
    }

    private func explanation(for action: HotKeyAction, default purpose: String) -> String {
        if let message = settings.hotKeyMessages[action] { return message }
        if let combo = settings.keyCombos[action], combo.replacesEverydayKey {
            return "\(combo.displayName) won't do its usual job in any app while it is the hotkey."
        }
        return purpose
    }

    @ViewBuilder private var accessibilityStatus: some View {
        if settings.hasAccessibilityAccess {
            Label("On", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        } else {
            Button("Turn On…") { settings.openAccessibilitySettings() }
        }
    }

    private func footer(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Shows one action's hotkey and lets the user record or clear it.
private struct HotKeyField: View {
    let settings: AppSettings
    let action: HotKeyAction

    var body: some View {
        HStack {
            Button(title) {
                isRecording ? settings.stopRecording() : settings.startRecording(action)
            }
            if settings.keyCombos[action] != nil, !isRecording {
                Button("Clear hotkey", systemImage: "xmark.circle.fill") { settings.clearHotKey(action) }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
        }
    }

    private var isRecording: Bool { settings.recording == action }

    private var title: String {
        isRecording ? "Press a key or combination…" : settings.keyCombos[action]?.displayName ?? "Set Hotkey…"
    }
}
