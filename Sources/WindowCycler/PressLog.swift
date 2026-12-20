import AppKit
import OSLog

/// Records what each hotkey press did, for diagnosing switching problems.
/// It holds app names and timings only, never window titles.
///
/// Read it with:
/// `/usr/bin/log show --last 10m --predicate 'subsystem == "local.window-cycler"'`
enum PressLog {
    private static let logger = Logger(subsystem: "local.window-cycler", category: "press")

    static func note(_ message: String) {
        logger.notice("\(message, privacy: .public)")
    }

    static func milliseconds(since start: TimeInterval) -> Int {
        Int((ProcessInfo.processInfo.systemUptime - start) * 1000)
    }

    /// A short label that tells windows of one app apart without their titles.
    static func label(_ window: AccessibilityWindow) -> String {
        let app = NSRunningApplication(processIdentifier: window.processID)?.localizedName ?? "?"
        return "\(app)#\(UInt(bitPattern: window.hashValue) % 1000)"
    }
}
