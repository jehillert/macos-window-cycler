import AppKit
import CycleCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let switcher = WindowSwitcher()
    private lazy var doublePress = DoublePressDetector(
        onSingle: { [weak self] in self?.switcher.activateNextWindow() },
        onDouble: { [weak self] in self?.switcher.activateNextDisplay() }
    )
    private var settings: AppSettings?
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        AccessibilityWindow.limitWaitingForApps()
        let hotKeys = HotKeyAction.allCases.map { action in
            (action, HotKey(action: action) { [weak self] in self?.hotKeyPressed(for: action) })
        }
        let settings = AppSettings(hotKeys: Dictionary(uniqueKeysWithValues: hotKeys))
        self.settings = settings
        statusItem = makeStatusItem()

        if settings.keyCombos[.nextWindow] == nil || !settings.hasAccessibilityAccess {
            showSettings()
        }
    }

    /// Gives lock keys their normal jobs back.
    func applicationWillTerminate(_ notification: Notification) {
        KeyboardMapping.apply(for: [])
    }

    /// Opening the app again while it runs is another way to reach Settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    private func hotKeyPressed(for action: HotKeyAction) {
        guard let settings, AXIsProcessTrusted() else {
            showSettings()
            return
        }
        switch action {
        case .nextWindow where settings.displayTrigger == .doublePress:
            doublePress.press(waiting: .milliseconds(Int(settings.doublePressWait)))
        case .nextWindow:
            switcher.activateNextWindow()
        case .nextDisplay:
            switcher.activateNextDisplay()
        }
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = StatusIcon.make()
        item.button?.toolTip = "macos-window-cycler"

        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit macos-window-cycler", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"
        )
        item.menu = menu
        return item
    }

    @objc private func showSettings() {
        guard let settings else { return }
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings)))
            window.title = "macos-window-cycler Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
        // macOS may refuse to activate a menu bar app, which would leave the window
        // hidden behind the active app's windows.
        settingsWindow?.orderFrontRegardless()
    }

    /// Dropping the window also ends the view's permission checks.
    func windowWillClose(_ notification: Notification) {
        settings?.stopRecording()
        settingsWindow = nil
    }

    func windowDidResignKey(_ notification: Notification) {
        settings?.stopRecording()
    }
}
