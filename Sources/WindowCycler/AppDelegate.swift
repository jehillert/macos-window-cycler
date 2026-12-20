import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let switcher = WindowSwitcher()
    private var settings: AppSettings?
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        AccessibilityWindow.limitWaitingForApps()
        let hotKey = HotKey { [weak self] in self?.hotKeyPressed() }
        let settings = AppSettings(hotKey: hotKey)
        self.settings = settings
        statusItem = makeStatusItem()

        if settings.keyCombo == nil || !settings.hasAccessibilityAccess {
            showSettings()
        }
    }

    /// Gives a lock key its normal job back.
    func applicationWillTerminate(_ notification: Notification) {
        KeyboardMapping.apply(for: nil)
    }

    /// Opening the app again while it runs is another way to reach Settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    private func hotKeyPressed() {
        if AXIsProcessTrusted() {
            switcher.activateNextWindow()
        } else {
            showSettings()
        }
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = StatusIcon.make()
        item.button?.toolTip = "Window Cycler"

        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Window Cycler", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"
        )
        item.menu = menu
        return item
    }

    @objc private func showSettings() {
        guard let settings else { return }
        if settingsWindow == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings)))
            window.title = "Window Cycler Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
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
