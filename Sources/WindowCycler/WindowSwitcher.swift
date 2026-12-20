import CoreGraphics
import CycleCore
import Foundation

/// Moves between windows and displays.
@MainActor
final class WindowSwitcher {
    /// How long macOS may take to report a window we just raised as the front one.
    private static let settlingTime: TimeInterval = 0.4

    private var rings: [CGDirectDisplayID: CycleRing<AccessibilityWindow>] = [:]
    private var lastSwitch: (display: CGDirectDisplayID, time: TimeInterval)?

    /// Activates the next window on the active display.
    func activateNextWindow() {
        guard let layout = ScreenLayout.current() else { return }
        let display = layout.activeDisplay
        let windows = layout.windows(on: display)
        var ring = rings[display] ?? CycleRing()
        var isSettling = lastSwitch.map {
            $0.display == display && ProcessInfo.processInfo.systemUptime - $0.time < Self.settlingTime
        } ?? false

        // Skip windows that refuse to come forward, trying each at most once.
        for _ in windows.dropFirst() {
            guard let window = ring.next(stack: windows, trustRing: isSettling) else { break }
            if activate(window) { break }
            isSettling = true
        }
        rings[display] = ring
        lastSwitch = (display, ProcessInfo.processInfo.systemUptime)
    }

    /// Activates the front window of the next display that has one.
    func activateNextDisplay() {
        guard let layout = ScreenLayout.current() else { return }
        for display in layout.otherDisplays {
            if layout.windows(on: display).contains(where: activate) { return }
        }
    }

    private func activate(_ window: AccessibilityWindow) -> Bool {
        let start = ProcessInfo.processInfo.systemUptime
        let activated = window.activate()
        PressLog.note("""
            \(activated ? "activated" : "REFUSED") \(PressLog.label(window)) \
            in \(PressLog.milliseconds(since: start)) ms
            """)
        return activated
    }
}
