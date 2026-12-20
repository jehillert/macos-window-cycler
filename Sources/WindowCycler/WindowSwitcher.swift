import CoreGraphics
import CycleCore
import Foundation

/// Activates the next window on the active display each time it is asked.
@MainActor
final class WindowSwitcher {
    /// How long macOS may take to report a window we just raised as the front one.
    private static let settlingTime: TimeInterval = 0.4

    private var rings: [CGDirectDisplayID: CycleRing<AccessibilityWindow>] = [:]
    private var lastSwitch: (displayID: CGDirectDisplayID, time: TimeInterval)?

    func activateNextWindow() {
        let start = ProcessInfo.processInfo.systemUptime
        guard let stack = WindowStack.onActiveDisplay() else { return }
        let listing = stack.windows.map(PressLog.label).joined(separator: ", ")
        PressLog.note("listed in \(PressLog.milliseconds(since: start)) ms: \(listing)")
        var ring = rings[stack.displayID] ?? CycleRing()
        var isSettling = lastSwitch.map {
            $0.displayID == stack.displayID && ProcessInfo.processInfo.systemUptime - $0.time < Self.settlingTime
        } ?? false

        // Skip windows that refuse to come forward, trying each at most once.
        for _ in stack.windows.dropFirst() {
            guard let window = ring.next(stack: stack.windows, trustRing: isSettling) else { break }
            let activationStart = ProcessInfo.processInfo.systemUptime
            let activated = window.activate()
            PressLog.note("""
                \(activated ? "activated" : "REFUSED") \(PressLog.label(window)) \
                in \(PressLog.milliseconds(since: activationStart)) ms
                """)
            if activated { break }
            isSettling = true
        }
        rings[stack.displayID] = ring
        lastSwitch = (stack.displayID, ProcessInfo.processInfo.systemUptime)
    }
}
