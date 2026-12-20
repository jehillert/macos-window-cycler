import AppKit
import CycleCore

/// The displays and where the user is working, at one moment.
@MainActor
struct ScreenLayout {
    let activeDisplay: CGDirectDisplayID
    /// The other displays, in the order to visit them.
    let otherDisplays: [CGDirectDisplayID]

    private let focusedWindow: AccessibilityWindow?
    private let displays: [CGDirectDisplayID]
    private let frames: [CGRect]

    static func current() -> ScreenLayout? {
        let focused = NSWorkspace.shared.frontmostApplication.flatMap {
            AccessibilityWindow.focusedWindow(of: $0.processIdentifier)
        }
        let displays = activeDisplays()
        let frames = displays.map(CGDisplayBounds)

        let focusedIndex = focused?.frame.flatMap { bestDisplay(for: $0, among: frames) }
        let mainIndex = NSScreen.main?.displayID.flatMap { displays.firstIndex(of: $0) }
        guard let activeIndex = focusedIndex ?? mainIndex else { return nil }

        return ScreenLayout(
            activeDisplay: displays[activeIndex],
            otherDisplays: displaysAfter(activeIndex, among: frames).map { displays[$0] },
            focusedWindow: focused, displays: displays, frames: frames
        )
    }

    /// The normal windows on a display, front to back.
    func windows(on display: CGDirectDisplayID) -> [AccessibilityWindow] {
        let onDisplay = Self.onScreenWindows().filter { window in
            bestDisplay(for: window.frame, among: frames).map { displays[$0] } == display
        }
        var windows = Self.accessibilityWindows(matching: onDisplay)
        if let focusedWindow, let index = windows.firstIndex(of: focusedWindow) {
            windows.insert(windows.remove(at: index), at: 0)
        }
        return windows
    }

    private struct OnScreenWindow {
        let processID: pid_t
        let frame: CGRect
    }

    private static func activeDisplays() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        CGGetActiveDisplayList(0, nil, &count)
        var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
        CGGetActiveDisplayList(count, &displays, &count)
        return Array(displays.prefix(Int(count)))
    }

    /// Visible windows at the normal level, front to back. This leaves out
    /// minimized and hidden windows, other Spaces, the Dock, and the menu bar.
    private static func onScreenWindows() -> [OnScreenWindow] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { info in
            guard info[kCGWindowLayer as String] as? Int == 0,
                  let processID = info[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let frame = CGRect(dictionaryRepresentation: bounds)
            else { return nil }
            return OnScreenWindow(processID: processID, frame: frame)
        }
    }

    /// Pairs each on-screen window with its Accessibility counterpart.
    ///
    /// The two lists share no public identifier, so they are matched by app and
    /// frame. Windows of one app with identical frames pair up in list order.
    private static func accessibilityWindows(matching onScreen: [OnScreenWindow]) -> [AccessibilityWindow] {
        var unmatched: [pid_t: [(window: AccessibilityWindow, frame: CGRect)]] = [:]
        for processID in Set(onScreen.map(\.processID)) {
            unmatched[processID] = AccessibilityWindow.windows(of: processID).compactMap { window in
                window.frame.map { (window, $0) }
            }
        }
        return onScreen.compactMap { target in
            guard let index = unmatched[target.processID]?.firstIndex(where: { $0.frame.isClose(to: target.frame) })
            else { return nil }
            return unmatched[target.processID]?.remove(at: index).window
        }
    }
}

private extension CGRect {
    func isClose(to other: CGRect) -> Bool {
        let tolerance: CGFloat = 2
        return abs(minX - other.minX) <= tolerance && abs(minY - other.minY) <= tolerance
            && abs(width - other.width) <= tolerance && abs(height - other.height) <= tolerance
    }
}

private extension NSScreen {
    var displayID: CGDirectDisplayID? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
    }
}
