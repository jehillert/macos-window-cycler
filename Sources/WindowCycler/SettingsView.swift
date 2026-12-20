import SwiftUI

struct SettingsView: View {
    let settings: AppSettings

    var body: some View {
        Form {
            Section {
                LabeledContent("Hotkey") { hotKeyControls }
            } footer: {
                footer(hotKeyExplanation)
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
                    footer("macOS requires this before Window Cycler can switch windows.")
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

    @ViewBuilder private var hotKeyControls: some View {
        HStack {
            Button(hotKeyTitle) {
                settings.isRecording ? settings.stopRecording() : settings.startRecording()
            }
            if settings.keyCombo != nil, !settings.isRecording {
                Button("Clear hotkey", systemImage: "xmark.circle.fill") { settings.clearHotKey() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
        }
    }

    private var hotKeyExplanation: String {
        if let message = settings.hotKeyMessage { return message }
        if let combo = settings.keyCombo, combo.replacesEverydayKey {
            return "\(combo.displayName) won't do its usual job in any app while it is the hotkey."
        }
        return "Brings the next window on the active display to the front."
    }

    private var hotKeyTitle: String {
        settings.isRecording ? "Press a key or combination…" : settings.keyCombo?.displayName ?? "Set Hotkey…"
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
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
